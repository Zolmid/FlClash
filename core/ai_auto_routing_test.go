package core

import (
	"context"
	"fmt"
	"net"
	"net/http"
	"testing"
	"time"

	"core/clientbundle"

	metahttp "github.com/metacubex/http"
	"github.com/metacubex/mihomo/adapter/outbound"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel/statistic"
)

func TestManagedGeneralAutoKeepsNestedSubscriptionGroupNames(t *testing.T) {
	raw := config.DefaultRawConfig()
	raw.Proxy = []map[string]any{
		{"name": "hong-kong", "type": "ss"},
		{"name": "japan", "type": "ss"},
	}
	raw.ProxyGroup = []map[string]any{
		{"name": "catch-all", "type": "select", "proxies": []any{"primary", "DIRECT"}},
		{"name": "primary", "type": "select", "proxies": []any{"signed-auto", "hong-kong", "japan"}},
		{"name": "signed-auto", "type": "url-test", "proxies": []any{"hong-kong", "japan"}},
	}
	raw.Rule = []string{"RULE-SET,mainland,DIRECT", "RULE-SET,foreign,primary", "MATCH,catch-all"}
	compiled := withRoutingSelectors(raw, &RoutingLeaseSpec{BundleID: "bundle"})
	if compiled.ProxyGroup[2]["type"] != "select" || raw.ProxyGroup[2]["type"] != "url-test" {
		t.Fatal("the compiled automatic selector did not preserve the original subscription group")
	}
	picks := compiled.ProxyGroup[2]["proxies"].([]string)
	general := compiled.ProxyGroup[3]
	members := general["proxies"].([]string)
	if len(picks) != 1 || picks[0] != clientbundle.DefaultAutomaticGroup ||
		general["name"] != clientbundle.DefaultAutomaticGroup || len(members) != 3 ||
		members[0] != rejectProxyName || members[1] != "hong-kong" || members[2] != "japan" {
		t.Fatalf("unexpected general automatic configuration: %v, %v", picks, general)
	}
}

func TestAIOutboundRequiresObservedCountryBeforeMeasuring(t *testing.T) {
	proxy := networkNode(t, "HK-labelled-outbound")
	for _, tc := range []struct {
		country, ip      string
		trace            string
		eligible         bool
		expectedRequests int
	}{
		{"JP", "1.1.1.1", "", true, 2},
		{"HK", "1.1.1.1", "", false, 1},
		{"", "1.1.1.1", "loc=SG\nip=1.1.1.1\ncolo=HKG", true, 3},
		{"", "1.1.1.1", "loc=HK\nip=1.1.1.1\ncolo=SIN", false, 2},
		{"", "1.1.1.1", "loc=HK\nloc=JP\nip=1.1.1.1", false, 2},
		{"SG", "127.0.0.1", "", false, 2},
	} {
		t.Run(tc.country+"/"+tc.ip+"/"+tc.trace, func(t *testing.T) {
			calls := 0
			result := measureAIOutbound(context.Background(), proxy, func(_ context.Context, req probeRequest) *ProbeResult {
				t.Helper()
				calls++
				if req.proxy != proxy || !req.noRedirect || req.proxyName != "" {
					t.Fatal("probe escaped the authorized outbound")
				}
				switch req.url {
				case clientbundle.EgressObservationURL:
					return &ProbeResult{
						StatusCode: http.StatusOK,
						header:     metahttp.Header{"Content-Type": []string{"application/json"}},
						Body:       fmt.Sprintf(`{"ip":%q,"country":%q}`, tc.ip, tc.country),
					}
				case clientbundle.EgressTraceURL:
					return &ProbeResult{
						StatusCode: http.StatusOK,
						header:     metahttp.Header{"Content-Type": []string{"text/plain"}},
						Body:       tc.trace,
					}
				case aiLatencyURL:
					if calls != tc.expectedRequests {
						t.Fatal("latency probed before the egress was verified")
					}
					return &ProbeResult{StatusCode: http.StatusNoContent, Delay: 57}
				default:
					t.Fatal("unexpected probe target")
					return nil
				}
			})
			if result.valid != tc.eligible || calls != tc.expectedRequests || (result.valid && result.delay != 57) {
				t.Fatalf("eligible=%v delay=%d calls=%d", result.valid, result.delay, calls)
			}
		})
	}
}

func TestAIAutomaticSelectionIsNotRestoredFromASavedNode(t *testing.T) {
	lease := &RoutingLeaseSpec{Services: []RoutingLeaseServiceSpec{{
		GroupName: "AI", AutomaticGroup: "AI auto", ManualGroup: "AI manual",
	}}}
	saved := map[string]string{
		"AI": "AI auto", "AI auto": "old exit", "AI manual": "user choice", "general": "Hong Kong exit",
	}
	initial := initialRoutingSelections(lease, saved)
	if initial["AI auto"] != "" || initial["AI"] != "AI auto" || initial["AI manual"] != saved["AI manual"] ||
		initial["general"] != saved["general"] || saved["AI auto"] != "old exit" {
		t.Fatalf("unexpected routing state after restoring selections: %v", initial)
	}
}

func TestAIRaceSelectsFastestVerifiedExitAndRejectsUnverifiedWrites(t *testing.T) {
	fixture := newRoutingLeaseFixture(t)
	patchSelectGroup(map[string]string{"AI 服务": "AI 服务 · 手动"})
	spec := fixture.spec(2 * time.Minute)
	spec.Services[0].AIAutoProxies = []string{"us-exit", "sg-exit", "direct-alias", "nested-group"}
	guard := fixture.install(spec)
	patchSelectGroup(map[string]string{"AI 服务": "AI 自动"})
	state := activeRoutingLease
	service := state.services["AI 自动"]
	if len(service.aiAutoProxies) != 2 {
		t.Fatal("automatically probed non-outbound")
	}
	if res := handleChangeProxy(&ChangeProxyParams{GroupName: "AI 自动", ProxyName: "us-exit", RoutingLease: guard}); res.Message == "" {
		t.Fatal("lease RPC bypassed live egress check")
	}
	current := context.Background()
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(_ context.Context, proxy constant.Proxy) aiRaceResult {
		if proxy == fixture.sgExit {
			return aiRaceResult{delay: 12, valid: true}
		}
		return aiRaceResult{delay: 41, valid: true}
	}) {
		t.Fatal("race rejected its own result")
	}
	if got := groupNow(t, fixture.auto); got != "sg-exit" {
		t.Fatalf("automatic selection = %s", got)
	}
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(context.Context, constant.Proxy) aiRaceResult {
		return aiRaceResult{}
	}) || groupNow(t, fixture.auto) != "sg-exit" || routeState().AIUnavailable["AI 自动"] {
		t.Fatal("transient failure replaced a previously qualified exit")
	}
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(_ context.Context, proxy constant.Proxy) aiRaceResult {
		return aiRaceResult{delay: 25, valid: proxy == fixture.usExit}
	}) || groupNow(t, fixture.auto) != "us-exit" || routeState().AIUnavailable["AI 自动"] {
		t.Fatal("next live race did not recover when an exit became reachable")
	}
	patchSelectGroup(map[string]string{"AI 服务": "AI 服务 · 手动"})
	if applyAIAutoWinner(current, state, service, "us-exit", true) {
		t.Fatal("late result applied after manual selection")
	}
	if !handleInvalidateRoutingLease(guard) || groupNow(t, fixture.auto) != rejectProxyName {
		t.Fatal("revocation did not retire the selected exit")
	}
}

func TestRouteRaceAppliesBeforeSlowCandidateFinishes(t *testing.T) {
	slow := networkNode(t, "slow")
	fast := networkNode(t, "fast")
	proxies := map[string]constant.Proxy{"slow": slow, "fast": fast}
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	finishSlow := make(chan struct{})
	got := make(chan string, 2)
	done := make(chan bool, 1)
	go func() {
		_, ok := raceOutbounds(ctx, []string{"slow", "fast"}, proxies, rejectProxyName,
			func(ctx context.Context, proxy constant.Proxy) aiRaceResult {
				if proxy == slow {
					select {
					case <-ctx.Done():
						return aiRaceResult{}
					case <-finishSlow:
						return aiRaceResult{delay: 150, valid: true}
					}
				}
				return aiRaceResult{delay: 20, valid: true}
			},
			func(name string) bool { got <- name; return true },
		)
		done <- ok
	}()
	select {
	case name := <-got:
		if name != "fast" {
			t.Fatalf("picked %s first", name)
		}
	case <-ctx.Done():
		t.Fatal("no route selected while the slow probe was pending")
	}
	close(finishSlow)
	if !<-done || len(got) != 0 {
		t.Fatal("slower result displaced the route")
	}
}

func TestAIRaceMovesNewConnectionsOffExcludedExitWithoutClosingExistingFlows(t *testing.T) {
	fixture := newRoutingLeaseFixture(t)
	patchSelectGroup(map[string]string{"AI 服务": "AI 服务 · 手动"})
	spec := fixture.spec(2 * time.Minute)
	spec.Services[0].AIAutoProxies = []string{"us-exit", "sg-exit"}
	fixture.install(spec)
	patchSelectGroup(map[string]string{"AI 服务": "AI 自动", "AI 自动": "us-exit"})
	state := activeRoutingLease
	service := state.services["AI 自动"]

	track := func(exit, group constant.Proxy) string {
		local, peer := net.Pipe()
		conn := outbound.NewConn(local, exit.Adapter())
		conn.AppendToChains(group.Adapter())
		tracker := statistic.NewTCPTracker(conn, statistic.DefaultManager, &constant.Metadata{}, nil, 0, 0, false)
		t.Cleanup(func() {
			_ = tracker.Close()
			_ = peer.Close()
		})
		return tracker.ID()
	}
	excluded := track(fixture.usExit, fixture.auto)
	qualified := track(fixture.sgExit, fixture.auto)
	manual := track(fixture.usExit, fixture.manual)

	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	results := make(chan aiRaceResult, 2)
	results <- aiRaceResult{name: "sg-exit", delay: 12, valid: true}
	results <- aiRaceResult{name: "us-exit", excluded: true}
	applied := make(chan bool, 1)
	done := make(chan bool, 1)
	go func() {
		winner, ok := selectFromRouteResults(ctx, results, "us-exit", true, func(name string) bool {
			ok := applyAIAutoWinner(ctx, state, service, name, false)
			applied <- ok
			return ok
		})
		done <- ok && winner.name == "sg-exit"
	}()
	defer func() {
		close(results)
		if !<-done {
			t.Error("the qualified replacement did not win")
		}
	}()
	select {
	case ok := <-applied:
		if !ok || groupNow(t, fixture.auto) != "sg-exit" {
			t.Fatal("the qualified replacement was not applied")
		}
	case <-ctx.Done():
		t.Fatal("race waited for the remaining probes")
	}
	if statistic.DefaultManager.Get(excluded) == nil {
		t.Fatal("an established AI flow was closed when its route became ineligible for new connections")
	}
	if statistic.DefaultManager.Get(qualified) == nil || statistic.DefaultManager.Get(manual) == nil {
		t.Fatal("the race closed an unrelated flow")
	}
}

type cachedDelayProxy struct {
	constant.Proxy
	history []constant.DelayHistory
}

func (p cachedDelayProxy) ExtraDelayHistories() map[string]constant.ProxyState {
	return map[string]constant.ProxyState{aiLatencyURL: {History: p.history}}
}

func TestAICachedDelayStillRequiresLiveNonHongKongExit(t *testing.T) {
	proxy := cachedDelayProxy{
		Proxy:   networkNode(t, "cached"),
		history: []constant.DelayHistory{{Time: time.Now(), Delay: 36}},
	}
	for _, country := range []string{"JP", "HK"} {
		result := measureAIOutbound(context.Background(), proxy, func(_ context.Context, req probeRequest) *ProbeResult {
			if req.url != clientbundle.EgressObservationURL {
				t.Fatal("fresh delay was tested twice")
			}
			return &ProbeResult{
				StatusCode: http.StatusOK,
				header:     metahttp.Header{"Content-Type": []string{"application/json"}},
				Body:       fmt.Sprintf(`{"ip":"1.1.1.1","country":%q}`, country),
			}
		})
		if country == "JP" && (!result.valid || result.delay != 36) {
			t.Fatalf("cached delay not reused: %+v", result)
		}
		if country == "HK" && (result.valid || !result.excluded) {
			t.Fatalf("cache admitted a Hong Kong exit: %+v", result)
		}
	}
}
