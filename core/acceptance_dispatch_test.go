//go:build zolnit_acceptance

package core

import (
	"bytes"
	"encoding/json"
	"encoding/pem"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/ca"
)

type dispatchAuditWriter struct {
	bytes.Buffer
	onReport func(acceptanceReport)
}

func (w *dispatchAuditWriter) Write(data []byte) (int, error) {
	for _, line := range bytes.Split(data, []byte{10}) {
		var report acceptanceReport
		if json.Unmarshal(line, &report) == nil && w.onReport != nil {
			w.onReport(report)
		}
	}
	return w.Buffer.Write(data)
}

func dispatchProtocolFixture(t *testing.T, server *protocolServer, fingerprint string, renewed, bypass, missing bool) map[string]any {
	t.Helper()
	body := protocolFixture(t, "vless", server, fingerprint, false)
	data := body["data"].(map[string]any)
	roles := data["routing"].(map[string]any)["ui_groups"].([]any)
	returnGroup := roles[0].(map[string]any)["group"].(string)
	if renewed {
		data["bundle_id"] = "dispatch-renewed"
	}
	for _, id := range []string{"return_dispatch", "return_media_dispatch"} {
		roles = append(roles, map[string]any{"id": id, "group": "fixture." + id,
			"options": []any{map[string]any{"id": "local", "target": "fixture.local"}, map[string]any{"id": "return", "target": returnGroup}}})
	}
	if missing {
		roles = roles[:1]
	}
	data["routing"].(map[string]any)["ui_groups"] = roles
	acceptanceMutateDocument(t, body, func(document map[string]any) {
		groups := document["proxy-groups"].([]any)
		groups = append(groups, map[string]any{"name": "fixture.local", "type": "select", "proxies": []any{"DIRECT"}})
		for _, name := range []string{"fixture.return_dispatch", "fixture.return_media_dispatch"} {
			groups = append(groups, map[string]any{"name": name, "type": "select", "proxies": []any{"fixture.local", returnGroup}})
		}
		document["proxy-groups"] = groups
		target := "fixture.return_dispatch"
		if bypass {
			target = returnGroup
		}
		document["rules"] = []any{"RULE-SET,synthetic-cn," + target, "MATCH,DIRECT"}
		if renewed {
			document["rule-providers"].(map[string]any)["synthetic-cn"].(map[string]any)["payload"] = []any{"127.0.0.0/8", "192.0.2.0/24"}
		}
	})
	return body
}

func TestAcceptanceReturnDispatchIsolated(t *testing.T) {
	scenario := os.Getenv("ZOLNIT_ACCEPTANCE_DISPATCH_CHILD")
	if scenario == "" {
		for _, name := range []string{"normal", "disabled", "bypass_parent", "metadata_loss"} {
			t.Run(name, func(t *testing.T) {
				command := exec.Command(os.Args[0], "-test.run=^TestAcceptanceReturnDispatchIsolated$", "-test.timeout=40s")
				command.Env = append(os.Environ(), "ZOLNIT_ACCEPTANCE_DISPATCH_CHILD="+name)
				if output, err := command.CombinedOutput(); err != nil {
					t.Fatalf("isolated dispatch %s: %v\n%s", name, err, output)
				}
			})
		}
		return
	}
	cert, key, fingerprint, err := ca.NewRandomTLSKeyPair(ca.KeyPairTypeP256)
	if err != nil {
		t.Fatal("synthetic certificate")
	}
	var hits atomic.Int32
	destination := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		hits.Add(1)
		w.WriteHeader(204)
	}))
	defer destination.Close()
	forwarder := &protocolTunnel{allowedAddr: destination.Listener.Addr().String()}
	server := startVLESSInbound(t, forwarder, cert, key)
	defer server.listener.Close()
	initial := dispatchProtocolFixture(t, server, fingerprint, false, scenario == "bypass_parent", false)
	renewed := dispatchProtocolFixture(t, server, fingerprint, true, false, scenario == "metadata_loss")
	parts := []string{acceptanceInstall("install", initial)}
	if scenario != "disabled" {
		parts = append(parts, acceptanceInstall("renew", renewed))
	}
	set := acceptanceAction("set_return_routing")
	set["enabled"], set["role"] = true, "hk_lite"
	parts = append(parts, acceptanceLine(set), acceptanceLine(acceptanceAction("finish")))
	var last acceptanceReport
	probeCount := int32(0)
	output := &dispatchAuditWriter{onReport: func(report acceptanceReport) {
		last = report
		if !report.OK || (report.Action != "install" && report.Action != "renew") {
			return
		}
		owner := handleGetClientBundleOwner()
		if owner == nil || owner.ReturnRouteGuard != nil {
			t.Fatal("retired dispatch exposed a return-route guard")
		}
		if ca.AddCertificate(string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: destination.Certificate().Raw}))) != nil {
			t.Fatal("synthetic trust")
		}
		result := handleProbe(&ProbeParams{Url: destination.URL, Timeout: 5000})
		target := "fixture.return_dispatch"
		if scenario == "bypass_parent" && report.Action == "install" {
			target = initial["data"].(map[string]any)["routing"].(map[string]any)["ui_groups"].([]any)[0].(map[string]any)["group"].(string)
		}
		if result == nil || result.Error != "" || result.StatusCode != http.StatusNoContent ||
			len(result.Chains) == 0 || result.Chains[0] != directProxyName || !nativeContains(result.Chains, target) {
			t.Fatalf("retired dispatch did not keep the original rule and go direct: %+v", result)
		}
		probeCount++
	}}
	input := &acceptanceStages{parts: parts}
	if RunClientBundleAcceptance(input, output, strings.Repeat("a", 40), 10*time.Second) ||
		last.Action != "set_return_routing" || last.Code != "return_unavailable" {
		t.Fatalf("retired dispatch accepted a write: %s", output.String())
	}
	wantProbes := int32(2)
	if scenario == "disabled" {
		wantProbes = 1
	}
	if probeCount != wantProbes || hits.Load() != wantProbes || forwarder.forwards.Load() != 0 {
		t.Fatalf("wrong dispatch network counts: probes=%d hits=%d forwards=%d", probeCount, hits.Load(), forwarder.forwards.Load())
	}
	if isInit.Load() || currentConfig != nil {
		t.Fatal("acceptance Core not cleaned")
	}
}
