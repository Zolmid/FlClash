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
	aiLatencyURL   = defaultTestURL
	aiRaceWorkers  = 4
)

var aiRaceSlots = make(slots, aiRaceWorkers)

func stopAIAutoRacesLocked(state *routingLeaseState) {
	if state == nil {
		return
	}
	for _, service := range state.serviceOrder {
		stopAIRacesLocked(service)
	}
}

func stopAIRacesLocked(service *routingLeaseService) {
	if service.aiAutoCancel != nil {
		service.aiAutoCancel()
		service.aiAutoCancel = nil
	}
	stopAIManualWatchLocked(service)
}

func reconcileAIAutoRaceLocked(state *routingLeaseState, service *routingLeaseService) {
	reconcileAIManualWatchLocked(state, service)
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

func applyAIAutoWinner(ctx context.Context, state *routingLeaseState, service *routingLeaseService,
	name string, finished, retireCurrent bool,
) bool {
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
	current := service.automaticSelector.Now()
	changed := current != name
	if changed {
		if err := service.automaticSelector.Set(name); err != nil {
			return false
		}
		if name == rejectProxyName {
			closeConnectionsForSelection(service.automaticGroup, name)
		} else if retireCurrent {
			closeConnectionsForExcludedSelection(service.automaticGroup, current)
		}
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
	name     string
	delay    int64
	valid    bool
	excluded bool
}

func runAIAutoRace(ctx context.Context, state *routingLeaseState, service *routingLeaseService) {
	names := make([]string, 0, len(service.aiAutoProxies))
	for name := range service.aiAutoProxies {
		names = append(names, name)
	}
	sort.Strings(names)
	for ctx.Err() == nil {
		if !raceAIOutbounds(ctx, state, service, names, func(ctx context.Context, proxy constant.Proxy) aiRaceResult {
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
	measure func(context.Context, constant.Proxy) aiRaceResult) bool {
	selectMu.Lock()
	ensureRoutingLeaseFreshLocked()
	if !aiAutoRaceCurrentLocked(ctx, state, service) {
		selectMu.Unlock()
		return false
	}
	current := service.automaticSelector.Now()
	selectMu.Unlock()

	winner, ok := raceOutbounds(ctx, names, service.aiAutoProxies, current, measure, func(name string, retireCurrent bool) bool {
		return applyAIAutoWinner(ctx, state, service, name, false, retireCurrent)
	})
	if !ok {
		return false
	}
	if winner.valid {
		return applyAIAutoWinner(ctx, state, service, winner.name, true, false)
	}
	if !winner.excluded && service.aiAutoProxies[current] != nil {
		return applyAIAutoWinner(ctx, state, service, current, true, false)
	}
	return applyAIAutoWinner(ctx, state, service, rejectProxyName, true, false)
}

func raceOutbounds(ctx context.Context, names []string, proxies map[string]constant.Proxy, current string,
	measure func(context.Context, constant.Proxy) aiRaceResult, apply func(string, bool) bool,
) (aiRaceResult, bool) {
	now := time.Now()
	cached := make(map[string]int64, len(names))
	for _, name := range names {
		cached[name] = cachedRouteDelay(proxies[name], now)
	}
	ordered := append([]string(nil), names...)
	sort.SliceStable(ordered, func(i, j int) bool {
		a, b := ordered[i], ordered[j]
		if a == current || b == current {
			return a == current && b != current
		}
		return cached[a] > 0 && (cached[b] == 0 || cached[a] < cached[b])
	})

	jobs := make(chan string, len(ordered))
	results := make(chan aiRaceResult, len(ordered))
	for _, name := range ordered {
		jobs <- name
	}
	close(jobs)
	var workers sync.WaitGroup
	for range min(aiRaceWorkers, len(ordered)) {
		workers.Go(func() {
			for name := range jobs {
				if ctx.Err() != nil {
					return
				}
				result := measure(ctx, proxies[name])
				result.name = name
				results <- result
			}
		})
	}
	go func() {
		workers.Wait()
		close(results)
	}()

	return selectFromRouteResults(ctx, results, current, proxies[current] != nil, apply)
}

func selectFromRouteResults(ctx context.Context, results <-chan aiRaceResult, current string, currentPending bool,
	apply func(string, bool) bool,
) (aiRaceResult, bool) {
	var winner aiRaceResult
	currentExcluded := false
	applied := current
	for result := range results {
		if result.name == current {
			currentPending = false
			currentExcluded = result.excluded
		}
		if result.valid && (!winner.valid || result.delay < winner.delay ||
			(result.delay == winner.delay && result.name == current)) {
			winner = result
		}
		if currentPending {
			continue
		}
		next := ""
		if winner.valid {
			next = winner.name
		} else if currentExcluded {
			next = rejectProxyName
		}
		if next != "" && next != applied {
			if !apply(next, currentExcluded && applied == current) {
				return winner, false
			}
			applied = next
		}
	}
	winner.excluded = currentExcluded
	return winner, ctx.Err() == nil
}

func cachedRouteDelay(proxy constant.Proxy, now time.Time) int64 {
	if proxy == nil {
		return 0
	}
	history := proxy.ExtraDelayHistories()[aiLatencyURL].History
	if len(history) == 0 {
		return 0
	}
	latest := history[len(history)-1]
	age := now.Sub(latest.Time)
	if age < 0 || age >= aiRaceInterval || latest.Delay == 65535 {
		return 0
	}
	return int64(latest.Delay)
}

func measureAIOutbound(ctx context.Context, proxy constant.Proxy, probe func(context.Context, probeRequest) *ProbeResult) aiRaceResult {
	if proxy == nil || !aiRaceSlots.acquire(ctx) {
		return aiRaceResult{}
	}
	defer aiRaceSlots.release()
	country := aiOutboundCountry(ctx, proxy, probe)
	if country == "" || country == "HK" {
		return aiRaceResult{excluded: country == "HK"}
	}
	return measureRouteDelay(ctx, proxy, probe)
}

func aiOutboundCountry(ctx context.Context, proxy constant.Proxy, probe func(context.Context, probeRequest) *ProbeResult) string {
	country := observeAIOutbound(ctx, proxy, probe, clientbundle.EgressObservationURL, "application/json")
	if country == "" && ctx.Err() == nil {
		return observeAIOutbound(ctx, proxy, probe, clientbundle.EgressTraceURL, "text/plain")
	}
	return country
}

func measureRouteDelay(ctx context.Context, proxy constant.Proxy, probe func(context.Context, probeRequest) *ProbeResult) aiRaceResult {
	if delay := cachedRouteDelay(proxy, time.Now()); delay > 0 {
		return aiRaceResult{delay: delay, valid: true}
	}
	result := probe(ctx, probeRequest{
		method: http.MethodHead, url: aiLatencyURL, proxy: proxy,
		timeout: 5 * time.Second, noRedirect: true,
	})
	if result == nil || result.Error != "" || result.StatusCode != http.StatusNoContent {
		return aiRaceResult{}
	}
	return aiRaceResult{delay: result.Delay, valid: true}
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
