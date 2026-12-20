package core

import (
	"context"
	"maps"
	"net/http"
	"slices"
	"strings"
	"time"

	"core/clientbundle"

	"github.com/metacubex/mihomo/adapter/outboundgroup"
	"github.com/metacubex/mihomo/common/utils"
	"github.com/metacubex/mihomo/config"
	"github.com/metacubex/mihomo/constant"
	"github.com/metacubex/mihomo/tunnel"
)

var defaultAutoCancel context.CancelFunc

var routeDelayStatus = utils.IntRanges[uint16]{
	utils.NewRange[uint16](http.StatusNoContent, http.StatusNoContent),
}

func withManagedDefaultAutomaticGroup(raw *config.RawConfig, lease *RoutingLeaseSpec) []map[string]any {
	groups := raw.ProxyGroup
	if len(raw.Rule) == 0 || !isMatchRule(raw.Rule[len(raw.Rule)-1]) {
		return groups
	}
	_, matchTarget, _ := strings.Cut(raw.Rule[len(raw.Rule)-1], ",")
	automatic := clientbundle.DefaultAutomaticGroup
	index := make(map[string]int, len(groups))
	proxies := make(map[string]bool, len(raw.Proxy))
	for i, group := range groups {
		name, _ := group["name"].(string)
		if name == automatic {
			return groups
		}
		index[name] = i
	}
	for _, proxy := range raw.Proxy {
		name, _ := proxy["name"].(string)
		if name == automatic {
			return groups
		}
		proxies[name] = true
	}
	visited := map[string]bool{}
	for _, service := range lease.Services {
		visited[service.GroupName] = true
		visited[service.AutomaticGroup] = true
		visited[service.ManualGroup] = true
	}
	for name := strings.TrimSpace(matchTarget); !visited[name]; {
		i, found := index[name]
		if !found {
			break
		}
		visited[name] = true
		group := groups[i]
		members, _ := group["proxies"].([]any)
		if len(members) == 0 {
			break
		}
		switch group["type"] {
		case "select":
			name, _ = members[0].(string)
		case "url-test", "fallback":
			candidates := []string{rejectProxyName}
			for _, member := range members {
				if outbound, ok := member.(string); ok && proxies[outbound] {
					candidates = append(candidates, outbound)
				}
			}
			if len(candidates) == 1 {
				return groups
			}
			groups = slices.Clone(groups)
			// Existing rule targets and saved choices keep pointing to the
			// subscription group. It now delegates to the Core's selector.
			groups[i] = maps.Clone(group)
			groups[i]["type"] = "select"
			groups[i]["proxies"] = []string{automatic}
			delete(groups[i], "url")
			delete(groups[i], "interval")
			return append(groups, map[string]any{"name": automatic, "type": "select", "proxies": candidates})
		default:
			return groups
		}
	}
	return groups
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
				func(name string) bool {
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
