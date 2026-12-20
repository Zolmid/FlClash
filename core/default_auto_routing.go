package core

import (
	"context"
	"net/http"
	"time"

	"core/clientbundle"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/common/utils"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

var defaultAutoCancel context.CancelFunc

var routeDelayStatus = utils.IntRanges[uint16]{
	utils.NewRange[uint16](http.StatusNoContent, http.StatusNoContent),
}

func stopDefaultAutoLocked() {
	if defaultAutoCancel != nil {
		defaultAutoCancel()
		defaultAutoCancel = nil
	}
}

func startDefaultAutoLocked() {
	stopDefaultAutoLocked()
	group := tunnel.AllProxies()[clientbundle.DefaultAutomaticGroup]
	selector, ok := adapterAs[*outboundgroup.Selector](group)
	if !ok || selector == nil {
		return
	}
	proxies := map[string]constant.Proxy{}
	var names []string
	for _, proxy := range selector.Proxies() {
		if isLeaseNetworkProxy(proxy) {
			proxies[proxy.Name()] = proxy
			names = append(names, proxy.Name())
		}
	}
	if len(names) == 0 {
		return
	}
	ctx, cancel := context.WithCancel(context.Background())
	defaultAutoCancel = cancel
	safeGo("default automatic routing", func() {
		current := func() string {
			selectMu.Lock()
			defer selectMu.Unlock()
			return selector.Now()
		}
		for ctx.Err() == nil {
			_, ok := raceOutbounds(ctx, names, proxies, current(),
				func(ctx context.Context, proxy constant.Proxy) aiRaceResult {
					if !aiRaceSlots.acquire(ctx) {
						return aiRaceResult{}
					}
					defer aiRaceSlots.release()
					if delay := cachedRouteDelay(proxy, time.Now()); delay > 0 {
						return aiRaceResult{delay: delay, valid: true}
					}
					probeCtx, cancel := context.WithTimeout(ctx, defaultDelayTestTimeout)
					defer cancel()
					_, err := proxy.URLTest(probeCtx, aiLatencyURL, routeDelayStatus)
					if err != nil || probeCtx.Err() != nil {
						return aiRaceResult{}
					}
					delay := cachedRouteDelay(proxy, time.Now())
					return aiRaceResult{delay: delay, valid: delay > 0}
				},
				func(name string, _ bool) bool {
					selectMu.Lock()
					defer selectMu.Unlock()
					if ctx.Err() != nil || tunnel.AllProxies()[group.Name()] != group {
						return false
					}
					if err := selector.Set(name); err != nil {
						return false
					}
					refreshRouteLocked(false)
					return true
				},
			)
			if !ok {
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
	})
}
