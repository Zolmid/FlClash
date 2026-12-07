package core

import (
	"context"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"sync/atomic"
	"testing"
)

func TestOwnedRelayReusesTLSConnectionWithinResolverGeneration(t *testing.T) {
	var connections atomic.Int32
	server := httptest.NewUnstartedServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Authorization") != "Bearer fixture" || r.URL.Query().Get("host") == "" {
			t.Error("relay request lost authentication or hostname")
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = io.WriteString(w, `{"addresses":["192.0.2.1"],"ttl":60}`)
	}))
	server.Config.ConnState = func(_ net.Conn, state http.ConnState) {
		if state == http.StateNew {
			connections.Add(1)
		}
	}
	server.StartTLS()
	defer server.Close()
	resolver := &ownedDNSResolver{
		config:      OwnedDNSConfig{Relay: server.URL, Authorization: "Bearer fixture"},
		relayClient: server.Client(),
	}

	for _, host := range []string{"first.nodes.zolmid.com", "second.nodes.zolmid.com"} {
		if _, err := resolver.relay(context.Background(), host, 0); err != nil {
			t.Fatal(err)
		}
	}
	if got := connections.Load(); got != 1 {
		t.Fatalf("two queries used %d TLS connections", got)
	}
	resolver.invalidateCache()
	if _, err := resolver.relay(context.Background(), "first.nodes.zolmid.com", 0); !errors.Is(err, context.Canceled) {
		t.Fatalf("old generation reached the relay: %v", err)
	}
	if client := resolver.relayFor(1); client == nil || client == server.Client() {
		t.Fatal("new generation reused the old client")
	}
	resolver.revoked.Store(true)
	if resolver.relayFor(1) != nil {
		t.Fatal("revoked resolver returned a relay client")
	}
}
