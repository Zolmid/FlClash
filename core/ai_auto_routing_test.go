package core

import (
	"context"
	"fmt"
	"net/http"
	"testing"
	"time"

	"core/clientbundle"

	metahttp "github.com/metacubex/http"
	"github.com/metacubex/mihomo/constant"
)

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
			delay, eligible := measureAIOutbound(context.Background(), proxy, func(_ context.Context, req probeRequest) *ProbeResult {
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
			if eligible != tc.eligible || calls != tc.expectedRequests || (eligible && delay != 57) {
				t.Fatalf("eligible=%v delay=%d calls=%d", eligible, delay, calls)
			}
		})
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
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(_ context.Context, proxy constant.Proxy) (int64, bool) {
		if proxy == fixture.sgExit {
			return 12, true
		}
		return 41, true
	}) {
		t.Fatal("race rejected its own result")
	}
	if got := groupNow(t, fixture.auto); got != "sg-exit" {
		t.Fatalf("automatic selection = %s", got)
	}
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(context.Context, constant.Proxy) (int64, bool) {
		return 0, false
	}) || groupNow(t, fixture.auto) != rejectProxyName || !routeState().AIUnavailable["AI 自动"] {
		t.Fatal("completed race without a verified exit did not report unavailable")
	}
	if !raceAIOutbounds(current, state, service, []string{"us-exit", "sg-exit"}, func(_ context.Context, proxy constant.Proxy) (int64, bool) {
		return 25, proxy == fixture.usExit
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
