package core

import (
	"context"
	"mime"
	"net/http"
	"sort"
	"sync"
	"time"

	"core/clientbundle"

	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

const (
	aiRaceInterval = time.Minute
	aiLatencyURL   = "https://www.gstatic.com/generate_204"
	aiRaceWorkers  = 4
)

var aiRaceSlots = make(slots, aiRaceWorkers)

func stopAIAutoRacesLocked(state *routingLeaseState) {
	if state == nil {
		return
	}
	for _, service := range state.serviceOrder {
		if service.aiAutoCancel != nil {
			service.aiAutoCancel()
			service.aiAutoCancel = nil
		}
	}
}

func reconcileAIAutoRaceLocked(state *routingLeaseState, service *routingLeaseService) {
	if state.revoked || len(service.aiAutoProxies) == 0 {
		return
	}
	if service.policySelector.Now() != service.automaticGroup {
		if service.aiAutoCancel != nil {
			service.aiAutoCancel()
			service.aiAutoCancel = nil
		}
		service.aiAutoUnavailable = false
		setSelectorRejectLocked(service.automaticGroup, service.automaticSelector)
		return
	}
	if service.aiAutoCancel == nil {
		ctx, cancel := context.WithCancel(context.Background())
		service.aiAutoCancel = cancel
		safeGo("AI automatic routing", func() { runAIAutoRace(ctx, state, service) })
	}
}

func aiAutoRaceCurrentLocked(ctx context.Context, state *routingLeaseState, service *routingLeaseService) bool {
	return ctx.Err() == nil && activeRoutingLease == state && !state.revoked &&
		state.services[service.automaticGroup] == service &&
		service.policySelector.Now() == service.automaticGroup
}

func applyAIAutoWinner(ctx context.Context, state *routingLeaseState, service *routingLeaseService, name string, finished bool) bool {
	selectMu.Lock()
	defer selectMu.Unlock()
	ensureRoutingLeaseFreshLocked()
	if !aiAutoRaceCurrentLocked(ctx, state, service) {
		return false
	}
	if name != rejectProxyName && (service.aiAutoProxies[name] == nil ||
		tunnel.AllProxies()[name] != service.aiAutoProxies[name]) {
		return false
	}
	changed := service.automaticSelector.Now() != name
	if changed {
		if err := service.automaticSelector.Set(name); err != nil {
			return false
		}
		closeConnectionsForSelection(service.automaticGroup, name)
	}
	if finished || name != rejectProxyName {
		unavailable := name == rejectProxyName
		changed = changed || service.aiAutoUnavailable != unavailable
		service.aiAutoUnavailable = unavailable
	}
	if changed {
		refreshRouteLocked(false)
	}
	return true
}

type aiRaceResult struct {
	name  string
	delay int64
	valid bool
}

func runAIAutoRace(ctx context.Context, state *routingLeaseState, service *routingLeaseService) {
	names := make([]string, 0, len(service.aiAutoProxies))
	for name := range service.aiAutoProxies {
		names = append(names, name)
	}
	sort.Strings(names)
	for ctx.Err() == nil {
		if !raceAIOutbounds(ctx, state, service, names, func(ctx context.Context, proxy constant.Proxy) (int64, bool) {
			return measureAIOutbound(ctx, proxy, runProbe)
		}) {
			return
		}
		timer := time.NewTimer(aiRaceInterval)
		select {
		case <-ctx.Done():
			timer.Stop()
			return
		case <-timer.C:
		}
	}
}

func raceAIOutbounds(ctx context.Context, state *routingLeaseState, service *routingLeaseService, names []string,
	measure func(context.Context, constant.Proxy) (int64, bool)) bool {
	selectMu.Lock()
	ensureRoutingLeaseFreshLocked()
	if !aiAutoRaceCurrentLocked(ctx, state, service) {
		selectMu.Unlock()
		return false
	}
	current := service.automaticSelector.Now()
	selectMu.Unlock()

	winner := aiRaceResult{name: rejectProxyName}
	if proxy := service.aiAutoProxies[current]; proxy != nil {
		delay, ok := measure(ctx, proxy)
		if ok {
			winner = aiRaceResult{name: current, delay: delay, valid: true}
		} else if !applyAIAutoWinner(ctx, state, service, rejectProxyName, false) {
			return false
		}
	}
	jobs := make(chan string, len(names))
	results := make(chan aiRaceResult, len(names))
	for _, name := range names {
		if name != current {
			jobs <- name
		}
	}
	close(jobs)
	var workers sync.WaitGroup
	for range min(aiRaceWorkers, len(jobs)) {
		workers.Go(func() {
			for name := range jobs {
				if ctx.Err() != nil {
					return
				}
				delay, valid := measure(ctx, service.aiAutoProxies[name])
				results <- aiRaceResult{name: name, delay: delay, valid: valid}
			}
		})
	}
	go func() {
		workers.Wait()
		close(results)
	}()
	for result := range results {
		if result.valid && (!winner.valid || result.delay < winner.delay ||
			(result.delay == winner.delay && winner.name != current && result.name < winner.name)) {
			if !winner.valid && !applyAIAutoWinner(ctx, state, service, result.name, false) {
				return false
			}
			winner = result
		}
	}
	return applyAIAutoWinner(ctx, state, service, winner.name, true)
}

func measureAIOutbound(ctx context.Context, proxy constant.Proxy, probe func(context.Context, probeRequest) *ProbeResult) (int64, bool) {
	if proxy == nil || !aiRaceSlots.acquire(ctx) {
		return 0, false
	}
	defer aiRaceSlots.release()
	country := observeAIOutbound(ctx, proxy, probe, clientbundle.EgressObservationURL, "application/json")
	if country == "" && ctx.Err() == nil {
		country = observeAIOutbound(ctx, proxy, probe, clientbundle.EgressTraceURL, "text/plain")
	}
	if country == "" || country == "HK" {
		return 0, false
	}
	result := probe(ctx, probeRequest{
		method: http.MethodHead, url: aiLatencyURL, proxy: proxy,
		timeout: 5 * time.Second, noRedirect: true,
	})
	if result == nil || result.Error != "" || result.StatusCode != http.StatusNoContent {
		return 0, false
	}
	return result.Delay, true
}

func observeAIOutbound(ctx context.Context, proxy constant.Proxy, probe func(context.Context, probeRequest) *ProbeResult, url, contentType string) string {
	result := probe(ctx, probeRequest{
		method: http.MethodGet, url: url, proxy: proxy,
		timeout: 5 * time.Second, maxBody: 4097, noRedirect: true,
		headers: map[string]string{"Accept": contentType},
	})
	if result == nil || result.Error != "" || result.StatusCode != http.StatusOK {
		return ""
	}
	mimeType, _, err := mime.ParseMediaType(result.header.Get("Content-Type"))
	if err != nil || mimeType != contentType {
		return ""
	}
	if url == clientbundle.EgressTraceURL {
		country, _, _ := clientbundle.ParseEgressTrace(result.Body)
		return country
	}
	country, _, _ := clientbundle.ParseEgressCountry([]byte(result.Body))
	return country
}
