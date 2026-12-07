package core

import (
	"core/clientbundle"
	"encoding/json"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	C "github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

func TestIOSSerializedHandoffQuickSetup(t *testing.T) {
	_, fixtures := signedHome(t)
	if _, err := applySigned(t, fixtures["bundle1"]); err != nil {
		t.Fatal(err)
	}
	projection, err := handleProjectSignedSubscription(&SignedSubscriptionParams{AccountID: "account-1", DeviceID: signedTestDevice})
	if err != nil {
		t.Fatal(err)
	}
	prepared, code := clientbundle.Prepare([]byte(projection.Body), "account-1", "{}", routingLeaseNow())
	if code != "" {
		t.Fatal(code)
	}
	wire, err := os.ReadFile(os.Getenv("ZN_HANDOFF_WIRE"))
	if err != nil {
		t.Fatal(err)
	}
	var shared map[string]any
	if err = json.Unmarshal(wire, &shared); err != nil {
		t.Fatal(err)
	}
	setup := shared["setupParams"].(map[string]any)
	setup["routing-lease"] = routingLeaseForPrepared(prepared, &RoutingLeaseSpec{
		AccountID: "account-1", AccountGeneration: 1, SignedDeviceID: signedTestDevice, SignedSerial: 1,
		SignedIntent: signedIntentForTest(t), ConfigurationDigest: "compiled-wire", RenewalOverlay: "{}",
	})
	restart := shared["restartState"].(map[string]any)["setupParams"].(map[string]any)
	restart["routing-lease"] = setup["routing-lease"]
	directory := t.TempDir()
	input, output := filepath.Join(directory, "shared.json"), filepath.Join(directory, "runtime.json")
	wire, _ = json.Marshal(shared)
	if err = os.WriteFile(input, wire, 0600); err != nil {
		t.Fatal(err)
	}
	command := exec.Command(os.Getenv("ZN_HANDOFF_NATIVE_BINARY"), input, output)
	if result, err := command.CombinedOutput(); err != nil {
		t.Fatalf("native handoff: %v\n%s", err, result)
	} else {
		t.Log(string(result))
	}
	runtimeWire, err := os.ReadFile(output)
	if err != nil {
		t.Fatal(err)
	}
	oldSetup, oldApply := setupConfig, clientBundleApply
	defer func() { setupConfig, clientBundleApply = oldSetup, oldApply }()
	previousConfig := currentConfig
	t.Cleanup(func() { currentConfig = previousConfig })
	previousProxies, previousProviders := tunnel.AllProxies(), tunnel.Providers()
	t.Cleanup(func() { tunnel.UpdateProxies(previousProxies, previousProviders) })
	validated := 0
	validate := func(fromStore *clientbundle.Prepared, params *SetupParams) error {
		if fromStore == nil {
			return errors.New("signed handoff reached legacy YAML")
		}
		if fromStore.Bundle.Expires <= routingLeaseNow().Unix() || fromStore.Bundle.ID == prepared.Bundle.ID {
			return errors.New("cold start reused the expired projection")
		}
		raw, err := unmarshalRawConfig(fromStore.Document)
		if err != nil {
			return err
		}
		cfg, err := parsePlatformConfig(raw)
		if err != nil {
			return err
		}
		owned, err := ownedDNSForConfig(cfg, params.OwnedDNS)
		if err != nil {
			return err
		}
		if owned == nil || !owned.config.Strict || owned.config.Authorization != "Bearer synthetic-fixture" {
			return errors.New("strict authorized runtime lost")
		}
		if params.RoutingLease.SignedDeviceID != signedTestDevice {
			return errors.New("device changed")
		}
		if params.RoutingLease.SignedSerial != int64(validated+1) {
			return errors.New("effective signed serial was not renewed")
		}
		tunnel.UpdateProxies(cfg.Proxies, cfg.Providers)
		patchSelectGroup(params.SelectedMap)
		policy, err := selectableGroup("zn.group.7d6c0940067f8441016b14eb")
		if err != nil || policy.Now() != "zn.node.vless.7" {
			return errors.New("external restart did not restore the latest route")
		}
		currentConfig = cfg
		validated++
		return nil
	}
	// Replace only listener/provider activation; keep QuickSetup decoding, durable
	// signed projection, platform parsing and strict DNS validation on production code.
	setupConfig = func(params *SetupParams) error {
		return withSignedSetupLocked(params, func(p *clientbundle.Prepared) error { return validate(p, params) })
	}
	clientBundleApply = func(p *clientbundle.Prepared, params *SetupParams) (bool, error) {
		err := validate(p, params)
		return err == nil, err
	}
	initWire, _ := json.Marshal(InitParams{HomeDir: C.Path.HomeDir()})
	run := func(wire []byte) string {
		done := make(chan string, 1)
		QuickSetup(string(initWire), string(wire), func(result string) { done <- result })
		select {
		case result := <-done:
			return result
		case <-time.After(10 * time.Second):
			t.Fatal("QuickSetup timed out")
			return "timeout"
		}
	}
	// The widget may start long after the foreground's routing projection expired.
	routingLeaseNow = func() time.Time { return time.Unix(prepared.Bundle.Expires+1, 0) }
	if result := run(runtimeWire); result != "" || validated != 1 {
		t.Fatalf("positive QuickSetup: %q validations=%d", result, validated)
	}
	if _, err = os.Stat(filepath.Join(C.Path.HomeDir(), "config.yaml")); !errors.Is(err, os.ErrNotExist) {
		t.Fatal("legacy YAML unexpectedly created")
	}
	state, err := applySigned(t, fixtures["bundle2"])
	if err != nil {
		t.Fatal(err)
	}
	var liveUpdate SetupParams
	if err := json.Unmarshal(runtimeWire, &liveUpdate); err != nil {
		t.Fatal(err)
	}
	if err := setupConfig(&liveUpdate); methodCode(err) != "subscription_replay" {
		t.Fatalf("running Core accepted old serial: %v", err)
	}
	if result := run(runtimeWire); result != "" || validated != 2 {
		t.Fatalf("same-device serial renewal: %q validations=%d", result, validated)
	}
	if state.SubscriptionExpiresAt == nil {
		t.Fatal("fixture requires a bounded signed subscription")
	}
	routingLeaseNow = func() time.Time { return time.Unix(*state.SubscriptionExpiresAt, 0) }
	if result := run(runtimeWire); result != string(clientbundle.ErrExpired) || validated != 2 {
		t.Fatalf("expired subscription: %q validations=%d", result, validated)
	}
	if _, err := applySigned(t, fixtures["revoked3"]); err != nil {
		t.Fatal(err)
	}
	if result := run(runtimeWire); result != string(clientbundle.ErrTombstone) || validated != 2 {
		t.Fatalf("revoked subscription: %q validations=%d", result, validated)
	}
	t.Log("PASS widget cold start reprojects a valid subscription; expired and revoked subscriptions rejected")
	t.Log("PASS external restart restores the latest route")
}
