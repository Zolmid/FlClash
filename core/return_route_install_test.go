package core

import (
	"bytes"
	"core/clientbundle"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"os"
	"os/exec"
	"path/filepath"
	"testing"
	"time"

	"github.com/metacubex/mihomo/constant"
	"go.yaml.in/yaml/v3"
)

func returnInstallBody(t *testing.T, downgrade bool) []byte {
	t.Helper()
	body, err := os.ReadFile("../packages/zolnit_client/test/fixtures/ui-groups-bundle-producer-v1.json")
	if err != nil {
		t.Fatal(err)
	}
	var data map[string]any
	if json.Unmarshal(body, &data) != nil {
		t.Fatal("invalid public fixture")
	}
	connection := data["connection"].(map[string]any)
	var original map[string]any
	if yaml.Unmarshal([]byte(connection["document"].(string)), &original) != nil {
		t.Fatal("invalid fixture document")
	}
	routing := data["routing"].(map[string]any)
	routing["nodes"] = []any{}
	role := routing["ui_groups"].([]any)[0].(map[string]any)
	options := role["options"].([]any)
	direct := options[0].(map[string]any)
	alias := map[string]any{"name": "synthetic-direct-role", "type": "select", "proxies": []any{direct["target"]}}
	direct["target"] = alias["name"]
	groups := append(original["proxy-groups"].([]any), alias)
	targets := map[string]bool{}
	for _, raw := range options {
		targets[raw.(map[string]any)["target"].(string)] = true
	}
	lite := options[1].(map[string]any)["target"].(string)
	for _, raw := range groups {
		group := raw.(map[string]any)
		group["type"] = "select"
		delete(group, "url")
		delete(group, "interval")
		if group["name"] == role["group"] {
			members := group["proxies"].([]any)
			members[0] = alias["name"]
		}
		if downgrade && targets[group["name"].(string)] && group["name"] != lite {
			group["proxies"] = []any{"REJECT"}
		}
	}
	document := map[string]any{"proxies": original["proxies"], "proxy-groups": groups,
		"rules": []any{"MATCH,DIRECT"}, "mixed-port": 0, "port": 0, "socks-port": 0,
		"external-controller": "", "dns": map[string]any{"enable": false},
		"tun": map[string]any{"enable": false}, "ntp": map[string]any{"enable": false}, "geo-auto-update": false}
	encoded, err := yaml.Marshal(document)
	if err != nil {
		t.Fatal(err)
	}
	hash := sha256.Sum256(encoded)
	connection["document"], connection["sha256"] = string(encoded), hex.EncodeToString(hash[:])
	if downgrade {
		data["bundle_id"] = "synthetic-downgrade"
	}
	encoded, err = json.Marshal(map[string]any{"data": data})
	if err != nil {
		t.Fatal(err)
	}
	return encoded
}

func TestReturnRouteInitialAndNativeRenewalInstall(t *testing.T) {
	if os.Getenv("ZOLNIT_RETURN_INSTALL_CHILD") != "1" {
		command := exec.Command(os.Args[0], "-test.run=^TestReturnRouteInitialAndNativeRenewalInstall$", "-test.timeout=20s")
		command.Env = append(os.Environ(), "ZOLNIT_RETURN_INSTALL_CHILD=1")
		if output, err := command.CombinedOutput(); err != nil {
			t.Fatalf("isolated installation failed: %v (output bytes=%d)", err, len(output))
		}
		return
	}
	begin, _ := bundleOwnerFixture(t)
	constant.SetHomeDir(t.TempDir())
	isRunning.Store(false)
	body := returnInstallBody(t, false)
	prepared, code := clientbundle.Prepare(body, "account-1", "{}", time.Unix(1001, 0))
	if code != "" || prepared.ReturnRoute != nil {
		t.Fatal("synthetic producer must prepare without return authority")
	}
	initialLease := &RoutingLeaseSpec{AccountID: "account-1", AccountGeneration: 7, RenewalOverlay: "{}",
		BundleID: prepared.Bundle.ID, ConfigurationDigest: prepared.Digest, ExpiresAt: 1100_000,
		ConnectionDigest: prepared.Bundle.Connection.SHA, MetadataDigest: prepared.MetadataDigest}
	for _, service := range prepared.Services {
		initialLease.Services = append(initialLease.Services, RoutingLeaseServiceSpec{
			GroupName: service.GroupName, AutomaticGroup: service.AutomaticGroup, ManualGroup: service.ManualGroup, AllowedProxies: service.AllowedProxies})
	}
	path := filepath.Join(constant.Path.HomeDir(), "config.yaml")
	if os.WriteFile(path, prepared.Document, 0600) != nil {
		t.Fatal("source write failed")
	}
	if err := applyConfig(&SetupParams{RoutingLease: initialLease}); err != nil {
		t.Fatal("initial Core setup failed:", err)
	}
	after, err := os.ReadFile(path)
	if err != nil || !bytes.Equal(after, prepared.Document) {
		t.Fatal("initial setup changed source bytes")
	}
	context := handleGetClientBundleOwner()
	if context == nil || context.ReturnRouteGuard != nil {
		t.Fatal("initial installation published a return-route guard")
	}
	begin.ClientBundleOwnerContext = *context
	owner, err := handleBeginClientBundleOwner(begin)
	if err != nil {
		t.Fatal(err)
	}
	applied, err := handleInstallClientBundle(&InstallClientBundleParams{Owner: owner, Sequence: 1, Body: string(returnInstallBody(t, true))})
	if err != nil || !applied {
		t.Fatal("native owner renewal failed:", err)
	}
	if clientBundleSetup.RoutingLease.ReturnRoute != nil || handleGetClientBundleOwner().ReturnRouteGuard != nil {
		t.Fatal("native renewal re-enabled retired return routing")
	}
	if currentConfig == nil || currentConfig.General.MixedPort != 0 || currentConfig.DNS.Enable || currentConfig.General.Tun.Enable {
		t.Fatal("synthetic installation enabled host networking")
	}
}
