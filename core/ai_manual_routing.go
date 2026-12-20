package core

import (
	"context"
	"errors"
	"maps"
	"time"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

type aiManualRoute struct {
	target     string
	verifiedAt time.Time
	revision   uint64
	cancel     context.CancelFunc
}

var errAIExitUnverified = errors.New("AI route exit could not be verified outside Hong Kong")

func safeAIManualPicks(lease *RoutingLeaseSpec, picks map[string]string) map[string]string {
	if lease == nil {
		return picks
	}
	safe := maps.Clone(picks)
	for _, service := range lease.Services {
		if service.AI || len(service.AIAutoProxies) > 0 {
			if safe[service.AutomaticGroup] != "" {
				safe[service.AutomaticGroup] = rejectProxyName
			}
			name := safe[service.ManualGroup]
			if name != "" && name != directProxyName {
				safe[service.ManualGroup] = rejectProxyName
			}
		}
	}
	return safe
}

func aiManualProxyLocked(service *routingLeaseService, name string) constant.Proxy {
	selector, ok := adapterAs[*outboundgroup.Selector](service.manualProxy)
	if !ok {
		return nil
	}
	proxy := tunnel.AllProxies()[name]
	if !isLeaseNetworkProxy(proxy) {
		return nil
	}
	for _, member := range selector.Proxies() {
		if member == proxy {
			return proxy
		}
	}
	return nil
}

func probeAIManualCountry(ctx context.Context, proxy constant.Proxy) string {
	if !aiRaceSlots.acquire(ctx) {
		return ""
	}
	defer aiRaceSlots.release()
	return aiOutboundCountry(ctx, proxy, runProbe)
}

func verifyAIManualSelectionLocked(state *routingLeaseState, service *routingLeaseService, name string,
	observe func(context.Context, constant.Proxy) string,
) error {
	service.aiManual.revision++
	if name == directProxyName || name == rejectProxyName {
		return nil
	}
	proxy := aiManualProxyLocked(service, name)
	if state.revoked || proxy == nil {
		return errRoutingLeaseProxyNotAllowed
	}
	revision := service.aiManual.revision
	ctx, cancel := context.WithTimeout(context.Background(), 12*time.Second)
	country := func() string {
		selectMu.Unlock()
		defer selectMu.Lock()
		return observe(ctx, proxy)
	}()
	finished := ctx.Err() == nil
	cancel()
	ensureRoutingLeaseFreshLocked()
	if activeRoutingLease != state || state.revoked || state.manualGroups[service.manualGroup] != service ||
		revision != service.aiManual.revision || aiManualProxyLocked(service, name) != proxy {
		return errRoutingLeaseInvalid
	}
	if !finished || country == "" || country == "HK" {
		if country == "HK" && service.aiManual.target == name {
			retireAIManualExitLocked(service, name)
		}
		return errAIExitUnverified
	}
	return nil
}

func aiManualSelectionAppliedLocked(state *routingLeaseState, service *routingLeaseService, name string) {
	stopAIManualWatchLocked(service)
	service.aiManual.target = name
	service.aiManual.verifiedAt = time.Now()
	reconcileAIManualWatchLocked(state, service)
}

func prepareAIManualActivationLocked(service *routingLeaseService) {
	service.aiManual.revision++
	if time.Since(service.aiManual.verifiedAt) >= aiRaceInterval {
		if selector, ok := adapterAs[pickableGroup](service.manualProxy); ok &&
			selector.Now() != directProxyName {
			setSelectorRejectLocked(service.manualGroup, selector)
		}
	}
}

func stopAIManualWatchLocked(service *routingLeaseService) {
	if service.aiManual.cancel != nil {
		service.aiManual.cancel()
		service.aiManual.cancel = nil
	}
}

func reconcileAIManualWatchLocked(state *routingLeaseState, service *routingLeaseService) {
	if !service.ai || state.revoked || service.policySelector == nil ||
		service.policySelector.Now() != service.manualGroup {
		stopAIManualWatchLocked(service)
		return
	}
	if service.aiManual.cancel != nil {
		return
	}
	name := service.aiManual.target
	proxy := aiManualProxyLocked(service, name)
	if proxy == nil {
		return
	}
	ctx, cancel := context.WithCancel(context.Background())
	service.aiManual.cancel = cancel
	delay := max(0, aiRaceInterval-time.Since(service.aiManual.verifiedAt))
	safeGo("AI manual routing", func() {
		for {
			timer := time.NewTimer(delay)
			select {
			case <-ctx.Done():
				timer.Stop()
				return
			case <-timer.C:
			}
			probeCtx, cancel := context.WithTimeout(ctx, 12*time.Second)
			country := probeAIManualCountry(probeCtx, proxy)
			cancel()
			selectMu.Lock()
			applied := applyAIManualObservationLocked(ctx, state, service, name, proxy, country)
			selectMu.Unlock()
			if !applied {
				return
			}
			delay = aiRaceInterval
		}
	})
}

func applyAIManualObservationLocked(ctx context.Context, state *routingLeaseState, service *routingLeaseService,
	name string, proxy constant.Proxy, country string,
) bool {
	ensureRoutingLeaseFreshLocked()
	if ctx.Err() != nil || state != activeRoutingLease || state.revoked ||
		state.manualGroups[service.manualGroup] != service || service.aiManual.target != name ||
		service.policySelector.Now() != service.manualGroup || aiManualProxyLocked(service, name) != proxy {
		return false
	}
	selector, ok := adapterAs[pickableGroup](service.manualProxy)
	if !ok {
		return false
	}
	if country == "" {
		return true
	}
	if country == "HK" {
		retireAIManualExitLocked(service, name)
		return false
	}
	service.aiManual.verifiedAt = time.Now()
	if selector.Now() != name && selector.Set(name) == nil {
		refreshRouteLocked(false)
	}
	return true
}

func retireAIManualExitLocked(service *routingLeaseService, name string) {
	service.aiManual.target = ""
	service.aiManual.verifiedAt = time.Time{}
	stopAIManualWatchLocked(service)
	selector, ok := adapterAs[pickableGroup](service.manualProxy)
	if ok && selector.Now() == name {
		selector.ForceSet(rejectProxyName)
		closeConnectionsForExcludedSelection(service.manualGroup, name)
		refreshRouteLocked(false)
	}
}
