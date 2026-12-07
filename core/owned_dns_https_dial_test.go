package core

import (
	"context"
	"crypto/tls"
	"errors"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"strings"
	"sync/atomic"
	"testing"
	"time"

	"github.com/metacubex/mihomo/component/dialer"
)

func TestOwnedHTTPSDialSkipsStalledTLSBeforeSendingPost(t *testing.T) {
	var requests atomic.Int32
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		requests.Add(1)
		payload, _ := io.ReadAll(r.Body)
		if r.Method != http.MethodPost || string(payload) != "fixture" {
			t.Error("unexpected request")
		}
		w.WriteHeader(http.StatusForbidden)
	}))
	defer server.Close()

	blockedClosed := make(chan struct{})
	blockedAddress := netip.MustParseAddr("2001:db8::1")
	healthyAddress := netip.MustParseAddr("192.0.2.1")
	dial := func(ctx context.Context, network, address string, _ ...dialer.Option) (net.Conn, error) {
		switch address {
		case "[2001:db8::1]:443":
			client, blocked := net.Pipe()
			go func() {
				defer close(blockedClosed)
				defer blocked.Close()
				_, _ = io.Copy(io.Discard, blocked)
			}()
			return client, nil
		case "192.0.2.1:443":
			return (&net.Dialer{}).DialContext(ctx, network, server.Listener.Addr().String())
		}
		return nil, errors.New("unexpected destination")
	}
	trust := server.Client().Transport.(*http.Transport).TLSClientConfig.Clone()
	trust.ServerName = server.Certificate().DNSNames[0]
	addresses := []netip.Addr{blockedAddress, healthyAddress}
	transport := &http.Transport{
		DialTLSContext: func(ctx context.Context, network, _ string) (net.Conn, error) {
			return ownedHTTPSDial(trust, 3*time.Second, nil, dial)(ctx, network, "443", addresses)
		},
	}
	defer transport.CloseIdleConnections()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, "https://link.zolmid.com/api/v1/test", strings.NewReader("fixture"))
	if err != nil {
		t.Fatal(err)
	}
	response, err := (&http.Client{Transport: transport}).Do(request)
	if err != nil {
		t.Fatal(err)
	}
	response.Body.Close()
	if response.StatusCode != http.StatusForbidden || requests.Load() != 1 {
		t.Fatalf("status=%d requests=%d", response.StatusCode, requests.Load())
	}
	select {
	case <-blockedClosed:
	case <-ctx.Done():
		t.Fatal("losing TLS connection remained open")
	}

	wrongHost := trust.Clone()
	wrongHost.ServerName = "invalid.example"
	if conn, err := ownedHTTPSDial(wrongHost, time.Second, nil, dial)(ctx, "tcp", "443", addresses[1:]); err == nil || conn != nil {
		t.Fatalf("TLS identity mismatch accepted: %v", err)
	}
}

func TestOwnedHTTPSDialClosesPendingHandshakeOnCancellation(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	dial := func(context.Context, string, string, ...dialer.Option) (net.Conn, error) {
		client, blocked := net.Pipe()
		t.Cleanup(func() { _ = blocked.Close() })
		cancel()
		return client, nil
	}
	conn, err := ownedHTTPSDial(&tls.Config{ServerName: firstPartyECHHost}, time.Second, nil, dial)(
		ctx, "tcp", "443", []netip.Addr{netip.MustParseAddr("192.0.2.1")},
	)
	if conn != nil || !errors.Is(err, context.Canceled) {
		t.Fatalf("cancellation was lost: %v", err)
	}
}
