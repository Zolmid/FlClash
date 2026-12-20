package core

import (
	"context"
	"maps"
	"testing"
	"time"

	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

func installAIManualFixture(t *testing.T) *routingLeaseFixture {
	t.Helper()
	fixture := newRoutingLeaseFixture(t)
	fixture.manual = selectorOver(t, "AI 服务 · 手动", fixture.direct, fixture.reject, fixture.usExit, fixture.sgExit)
	fixture.policy = selectorOver(t, "AI 服务", fixture.auto, fixture.manual, fixture.direct)
	proxies := maps.Clone(tunnel.AllProxies())
	proxies[fixture.manual.Name()] = fixture.manual
	proxies[fixture.policy.Name()] = fixture.policy
	tunnel.UpdateProxies(proxies, nil)
	patchSelectGroup(map[string]string{fixture.policy.Name(): directProxyName})
	spec := fixture.spec(2 * time.Minute)
	spec.Services[0].AI = true
	if fixture.install(spec) == nil {
		t.Fatal("AI routing lease was not installed")
	}
	return fixture
}

func TestAIManualSelectionUsesObservedCountry(t *testing.T) {
	fixture := installAIManualFixture(t)
	choose := func(name, country string) *ChangeProxyResult {
		return changeProxyWithAIProbe(&ChangeProxyParams{
			GroupName: fixture.manual.Name(),
			ProxyName: name,
		}, func(_ context.Context, proxy constant.Proxy) string {
			if proxy != tunnel.AllProxies()[name] {
				t.Fatal("the egress check used the wrong outbound")
			}
			return country
		})
	}
	if result := choose("sg-exit", "DE"); result.Message != "" || groupNow(t, fixture.manual) != "sg-exit" {
		t.Fatalf("a verified non-Hong-Kong exit was rejected: %+v", result)
	}
	for _, country := range []string{"HK", ""} {
		if result := choose("us-exit", country); result.Message == "" || groupNow(t, fixture.manual) != "sg-exit" {
			t.Fatalf("unqualified exit %q displaced the existing choice", country)
		}
	}
	if result := choose("sg-exit", "HK"); result.Message == "" || groupNow(t, fixture.manual) != rejectProxyName {
		t.Fatal("a previously selected exit stayed active after it was confirmed in Hong Kong")
	}
}

func TestAIManualSavedRouteRequiresNewVerification(t *testing.T) {
	fixture := installAIManualFixture(t)
	picks := map[string]string{fixture.manual.Name(): "us-exit"}
	spec := fixture.spec(2 * time.Minute)
	spec.Services[0].AI = true
	patchSelectGroup(safeAIManualPicks(spec, picks))
	if groupNow(t, fixture.manual) != rejectProxyName || picks[fixture.manual.Name()] != "us-exit" {
		t.Fatal("a saved AI route was applied before checking its exit")
	}

	selectMu.Lock()
	state := activeRoutingLease
	service := state.services[fixture.auto.Name()]
	service.aiManual.target = picks[fixture.manual.Name()]
	service.policySelector.ForceSet(fixture.manual.Name())
	if !applyAIManualObservationLocked(context.Background(), state, service, "us-exit", fixture.usExit, "AU") ||
		groupNow(t, fixture.manual) != "us-exit" {
		selectMu.Unlock()
		t.Fatal("the saved route could not be restored after verifying its current exit")
	}
	if !applyAIManualObservationLocked(context.Background(), state, service, "us-exit", fixture.usExit, "") ||
		groupNow(t, fixture.manual) != "us-exit" {
		selectMu.Unlock()
		t.Fatal("a transient failure discarded a previously verified choice")
	}
	if applyAIManualObservationLocked(context.Background(), state, service, "us-exit", fixture.usExit, "HK") ||
		groupNow(t, fixture.manual) != rejectProxyName {
		selectMu.Unlock()
		t.Fatal("the saved route was not retired on a confirmed Hong Kong exit")
	}
	selectMu.Unlock()
}
