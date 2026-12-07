package main

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/x509"
	"encoding/json"
	"fmt"
	"io"
	"net"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"reflect"
	"strings"
	"sync/atomic"
	"testing"
	"time"
)

type mockTransport func(*http.Request) (*http.Response, error)

func (f mockTransport) RoundTrip(request *http.Request) (*http.Response, error) {
	return f(request)
}

func mockUpstream(handler func(*http.Request) (int, string)) *http.Client {
	return &http.Client{Transport: mockTransport(func(request *http.Request) (*http.Response, error) {
		status, payload := handler(request)
		return &http.Response{
			StatusCode: status,
			Header:     http.Header{"Set-Cookie": {"session=fixture"}, "X-Upstream-Private": {"fixture"}},
			Body:       io.NopCloser(strings.NewReader(payload)),
		}, nil
	})}
}

func accountRequest(t *testing.T, handler *httpDNS, route string, body any, bearer, peer string) *httptest.ResponseRecorder {
	t.Helper()
	encoded, err := json.Marshal(body)
	if err != nil {
		t.Fatal(err)
	}
	r := httptest.NewRequest(http.MethodPost, "https://"+canonicalHost+route, bytes.NewReader(encoded))
	r.RequestURI = route
	r.RemoteAddr = peer
	r.Header.Set("Authorization", bearer)
	r.Header.Set("Cookie", "session=incoming-fixture")
	r.Header.Set("Origin", "https://caller.invalid")
	r.Header.Set("X-Forwarded-For", "198.51.100.1")
	w := httptest.NewRecorder()
	handler.ServeHTTP(w, r)
	return w
}

func TestSessionForwardsOnlyOfficialPasswordAndTOTPRequests(t *testing.T) {
	now := time.Now()
	issuer, signer := makeIssuer(t, now)
	deviceKey := ed25519Key(t)
	csr := createCSR(t, deviceKey)
	flow := strings.Repeat("a", 43)
	for _, tc := range []struct {
		name        string
		mode        string
		path        string
		credentials map[string]string
		status      int
		result      string
		issue       bool
	}{
		{"password", "password", passwordPath, map[string]string{"email": "fixture@example.invalid", "password": "fixture password"},
			200, `{"status":"success","data":{"auth_data":"Bearer login-fixture","number":9876543210123456789}}`, true},
		{"challenge", "password", passwordPath, map[string]string{"email": "fixture@example.invalid", "password": "fixture password"},
			202, fmt.Sprintf(`{"data":{"two_factor_required":true,"flow":%q}}`, flow), false},
		{"challenge_with_token", "password", passwordPath, map[string]string{"email": "fixture@example.invalid", "password": "fixture password"},
			200, `{"data":{"two_factor_required":true,"auth_data":"Bearer incomplete-fixture"}}`, false},
		{"invalid_upstream_token", "password", passwordPath, map[string]string{"email": "fixture@example.invalid", "password": "fixture password"},
			200, `{"data":{"auth_data":" "}}`, false},
		{"totp", "totp", totpPath, map[string]string{"flow": flow, "code": "012345"},
			201, `{"data":{"auth_data":"Bearer totp-fixture"}}`, true},
		{"rejected", "totp", totpPath, map[string]string{"flow": flow, "code": "012345"},
			401, `{"data":{"auth_data":"Bearer rejected-fixture"},"error":"unauthenticated"}`, false},
		{"upstream_throttle", "totp", totpPath, map[string]string{"flow": flow, "code": "012345"},
			429, `{"message":"rate limited"}`, false},
	} {
		t.Run(tc.name, func(t *testing.T) {
			calls := 0
			upstream := mockUpstream(func(r *http.Request) (int, string) {
				calls++
				if r.Method != http.MethodPost || r.URL.String() != caddyOrigin+tc.path ||
					r.Header.Get("Accept") != "application/json" || r.Header.Get("Content-Type") != "application/json" ||
					r.Header.Get("Authorization") != "" || r.Header.Get("Cookie") != "" ||
					r.Header.Get("X-Forwarded-For") != "" {
					t.Fatal("unexpected upstream request metadata")
				}
				expectedOrigin := ""
				if tc.mode == "totp" {
					expectedOrigin = caddyOrigin
				}
				if r.Header.Get("Origin") != expectedOrigin {
					t.Fatal("incorrect upstream Origin header")
				}
				var data map[string]string
				if err := json.NewDecoder(r.Body).Decode(&data); err != nil || !reflect.DeepEqual(data, tc.credentials) {
					t.Fatal("upstream credential fields changed")
				}
				return tc.status, tc.result
			})
			s := newHTTPDNS(deviceIssuer{issuer, signer}, netip.MustParseAddr(testAddress), upstream, time.Now)
			w := accountRequest(t, s, sessionRoute, sessionRequest{
				Mode: tc.mode, CSR: csr, Credentials: mustJSON(t, tc.credentials),
			}, "Bearer unrelated-fixture", "192.0.2.3:1234")
			var result sessionResponse
			if calls != 1 || w.Code != tc.status || json.Unmarshal(w.Body.Bytes(), &result) != nil ||
				string(result.Result) != tc.result || (result.Identity != nil) != tc.issue ||
				w.Header().Get("Cache-Control") != "no-store" || w.Header().Get("Set-Cookie") != "" ||
				w.Header().Get("X-Upstream-Private") != "" {
				t.Fatalf("bootstrap result did not match contract (status %d, upstream calls %d)", w.Code, calls)
			}
			if tc.issue && !deviceKey.Public().(ed25519.PublicKey).Equal(parseLeaf(t, result.Identity.Certificate).PublicKey) {
				t.Fatal("bootstrap certificate did not bind to the CSR")
			}
		})
	}
}

func mustJSON(t *testing.T, data any) json.RawMessage {
	t.Helper()
	raw, err := json.Marshal(data)
	if err != nil {
		t.Fatal(err)
	}
	return raw
}

func TestBearerEnrollmentChecksAccountAndDoesNotEchoCredentials(t *testing.T) {
	now := time.Now()
	issuer, signer := makeIssuer(t, now)
	csr := map[string]string{"csr": createCSR(t, ed25519Key(t))}
	const secret = "Bearer private-fixture"
	for _, tc := range []struct {
		name         string
		bearer       string
		originStatus int
		result       string
		status       int
	}{
		{"missing", "", 0, "", 401},
		{"invalid", "Basic private-fixture", 0, "", 401},
		{"confirmed", secret, 200, `{"data":{"email":"fixture@example.invalid","token":"private-fixture"}}`, 200},
		{"expired", secret, 403, `{"status":"fail","error":{"code":"session_expired"},"message":"private-fixture"}`, 403},
		{"invalid_shape", secret, 200, `{"data":{"token":"private-fixture"}}`, 403},
		{"invalid_response", secret, 200, "private-fixture", 502},
	} {
		t.Run(tc.name, func(t *testing.T) {
			calls := 0
			upstream := mockUpstream(func(r *http.Request) (int, string) {
				calls++
				if r.Method != http.MethodGet || r.URL.String() != caddyOrigin+accountPath ||
					r.Header.Get("Authorization") != secret || r.Header.Get("Cookie") != "" ||
					r.Header.Get("Origin") != "" || r.ContentLength != 0 {
					t.Fatal("bearer was not confined to the account request")
				}
				return tc.originStatus, tc.result
			})
			s := newHTTPDNS(deviceIssuer{issuer, signer}, netip.MustParseAddr(testAddress), upstream, time.Now)
			w := accountRequest(t, s, enrollmentRoute, csr, tc.bearer, "192.0.2.3:1234")
			if w.Code != tc.status || (calls == 0) != (tc.originStatus == 0) ||
				strings.Contains(w.Body.String(), "private-fixture") || w.Header().Get("Set-Cookie") != "" {
				t.Fatalf("unexpected account verification status %d, upstream calls %d", w.Code, calls)
			}
			if tc.status == http.StatusOK {
				var fields map[string]string
				if err := json.Unmarshal(w.Body.Bytes(), &fields); err != nil || len(fields) != 2 ||
					fields["certificate"] == "" || fields["expiresAt"] == "" {
					t.Fatal("expected direct certificate identity")
				}
			}
		})
	}
}

func TestAuthenticationSubjectThrottleAppliesAcrossIPAddresses(t *testing.T) {
	calls := 0
	s := newHTTPDNS(deviceIssuer{}, netip.MustParseAddr(testAddress), mockUpstream(func(*http.Request) (int, string) {
		calls++
		return 401, `{"message":"rejected"}`
	}), time.Now)
	csr := createCSR(t, ed25519Key(t))
	for i := range 6 {
		email := "fixture@example.invalid"
		if i == 5 {
			email = strings.ToUpper(email)
		}
		request := sessionRequest{Mode: "password", CSR: csr, Credentials: mustJSON(t, passwordCredentials{email, "fixture"})}
		w := accountRequest(t, s, sessionRoute, request, "", fmt.Sprintf("192.0.2.%d:5432", i+1))
		if i < 5 && w.Code != http.StatusUnauthorized {
			t.Fatalf("request below subject limit got %d", w.Code)
		}
		if i == 5 && (w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") == "") {
			t.Fatalf("request above subject limit got %d", w.Code)
		}
	}
	if calls != 5 {
		t.Fatalf("upstream saw %d requests", calls)
	}
}

func TestCaddyTransportUsesFixedLoopbackAndDoesNotFollowRedirects(t *testing.T) {
	t.Setenv("HTTPS_PROXY", "http://proxy.invalid:3128")
	t.Setenv("NO_PROXY", "")
	root, signer := makeIssuer(t, time.Now())
	clientCA, _ := makeIssuer(t, time.Now())
	cfg, err := serverTLS(serverCertificate(t, root, signer, []string{canonicalHost}), clientCA)
	if err != nil {
		t.Fatal(err)
	}
	var requests atomic.Int32
	caddy := httptest.NewUnstartedServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		requests.Add(1)
		if r.Host != canonicalHost || r.TLS.ServerName != canonicalHost ||
			r.URL.Path != passwordPath || r.Header.Get("Authorization") != "" {
			t.Error("incorrect direct Caddy host, TLS name, path or authorization")
		}
		w.Header().Set("Location", "https://never-dial.invalid/")
		writeJSON(w, http.StatusTemporaryRedirect, map[string]string{"message": "redirect-fixture"})
	}))
	caddy.TLS = cfg
	caddy.StartTLS()
	t.Cleanup(caddy.Close)
	upstream := newCaddyClient()
	t.Cleanup(upstream.CloseIdleConnections)
	transport := upstream.Transport.(*http.Transport)
	roots := x509.NewCertPool()
	roots.AddCert(root)
	transport.TLSClientConfig.RootCAs = roots
	var fixedDials atomic.Int32
	transport.DialContext = fixedCaddyDial(func(ctx context.Context, network, address string) (net.Conn, error) {
		fixedDials.Add(1)
		if network != "tcp" || address != "127.0.0.1:443" {
			t.Error("unexpected Caddy dial destination")
			return nil, errUpstream
		}
		dialer := net.Dialer{Timeout: time.Second}
		return dialer.DialContext(ctx, network, caddy.Listener.Addr().String())
	})
	bridge := httpDNS{upstream: upstream}
	status, _, err := bridge.callCaddy(context.Background(), http.MethodPost, passwordPath, []byte("{}"), "")
	if err != nil || status != http.StatusTemporaryRedirect || requests.Load() != 1 || fixedDials.Load() != 1 {
		t.Fatalf("direct Caddy returned status %d with %d requests and %d dials: %v", status, requests.Load(), fixedDials.Load(), err)
	}
	if _, err := transport.DialContext(context.Background(), "tcp", "never-dial.invalid:443"); err == nil || fixedDials.Load() != 1 {
		t.Fatal("transport permitted a noncanonical connection")
	}
}

func TestSessionInvalidUpstreamResponseIsBoundedAndSanitized(t *testing.T) {
	csr := createCSR(t, ed25519Key(t))
	for _, upstream := range []string{"<html>fixture</html>", `"` + strings.Repeat("x", maxAuthResponse) + `"`} {
		s := newHTTPDNS(deviceIssuer{}, netip.MustParseAddr(testAddress), mockUpstream(func(*http.Request) (int, string) {
			return 200, upstream
		}), time.Now)
		w := accountRequest(t, s, sessionRoute, sessionRequest{"password", csr, mustJSON(t, passwordCredentials{
			Email: "fixture@example.invalid", Password: "fixture",
		})}, "", "192.0.2.3:1234")
		if w.Code != http.StatusBadGateway || w.Body.String() != "{\"error\":\"upstream_unavailable\"}\n" {
			t.Fatalf("invalid upstream response was not sanitized (status %d)", w.Code)
		}
	}
}
