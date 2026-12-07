package main

import (
	"bytes"
	"crypto"
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/tls"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/json"
	"io"
	"log"
	"math/big"
	"net/http"
	"net/http/httptest"
	"net/netip"
	"strings"
	"sync"
	"testing"
	"time"
)

const testAddress = "192.0.2.17"

func serverCertificate(t *testing.T, issuer *x509.Certificate, signer crypto.Signer, hosts []string) tls.Certificate {
	t.Helper()
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	template := &x509.Certificate{
		SerialNumber: big.NewInt(2),
		Subject:      pkix.Name{CommonName: canonicalHost},
		DNSNames:     hosts,
		NotBefore:    issuer.NotBefore,
		NotAfter:     issuer.NotAfter,
		KeyUsage:     x509.KeyUsageDigitalSignature,
		ExtKeyUsage:  []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
	}
	leaf := signFixture(t, template, issuer, key.Public(), signer)
	return tls.Certificate{Certificate: [][]byte{leaf.Raw}, PrivateKey: key, Leaf: leaf}
}

func TestTLSRequiresSeparateClientCAAndPublicDNSName(t *testing.T) {
	now := time.Now()
	clientCA, clientSigner := makeIssuer(t, now)
	publicCA, publicSigner := makeIssuer(t, now)
	if _, err := serverTLS(serverCertificate(t, publicCA, publicSigner, []string{canonicalHost}), clientCA); err != nil {
		t.Fatal(err)
	}
	if _, err := serverTLS(serverCertificate(t, publicCA, publicSigner, nil), clientCA); err == nil {
		t.Fatal("accepted public TLS identity with only a common name")
	}
	if _, err := serverTLS(serverCertificate(t, clientCA, clientSigner, []string{canonicalHost}), clientCA); err == nil {
		t.Fatal("accepted a public TLS leaf signed by the client CA")
	}
}

func TestEnrollEd25519AndLookupOverTLS(t *testing.T) {
	for name, version := range map[string]uint16{"TLS12": tls.VersionTLS12, "TLS13": tls.VersionTLS13} {
		t.Run(name, func(t *testing.T) {
			now := time.Now()
			clientCA, clientSigner := makeIssuer(t, now)
			publicCA, publicSigner := makeIssuer(t, now)
			a := deviceIssuer{clientCA, clientSigner}
			upstream := mockUpstream(func(request *http.Request) (int, string) {
				return http.StatusOK, `{"data":{"email":"fixture@example.invalid"}}`
			})
			settings, err := serverTLS(serverCertificate(t, publicCA, publicSigner, []string{canonicalHost}), clientCA)
			if err != nil {
				t.Fatal(err)
			}
			server := httptest.NewUnstartedServer(newHTTPDNS(a, netip.MustParseAddr(testAddress), upstream, time.Now))
			server.Config.ErrorLog = log.New(io.Discard, "", 0)
			server.TLS = settings
			server.StartTLS()
			defer server.Close()

			root := x509.NewCertPool()
			root.AddCert(publicCA)
			client := func(leaf tls.Certificate) *http.Client {
				transport := &http.Transport{TLSClientConfig: &tls.Config{
					ServerName: canonicalHost,
					RootCAs:    root,
					MinVersion: version,
					MaxVersion: version,
				}}
				if len(leaf.Certificate) != 0 {
					transport.TLSClientConfig.GetClientCertificate = func(*tls.CertificateRequestInfo) (*tls.Certificate, error) {
						return &leaf, nil
					}
				}
				t.Cleanup(transport.CloseIdleConnections)
				return &http.Client{Transport: transport, Timeout: 5 * time.Second}
			}
			call := func(client *http.Client, method, route string, body io.Reader) (*http.Response, error) {
				request, err := http.NewRequest(method, server.URL+route, body)
				if err != nil {
					return nil, err
				}
				request.Host = canonicalHost + ":" + bootstrapPort
				if route == enrollmentRoute {
					request.Header.Set("Authorization", "Bearer fixture")
				}
				return client.Do(request)
			}
			require := func(client *http.Client, method, route string, body []byte, status int) []byte {
				t.Helper()
				response, err := call(client, method, route, bytes.NewReader(body))
				if err != nil {
					t.Fatal(err)
				}
				defer response.Body.Close()
				contents, err := io.ReadAll(response.Body)
				if err != nil {
					t.Fatal(err)
				}
				if response.StatusCode != status || response.Header.Get("Cache-Control") != "no-store" {
					t.Fatalf("%s %s got status %d and headers %v", method, route, response.StatusCode, response.Header)
				}
				if status != http.StatusOK && bytes.Contains(contents, []byte(testAddress)) {
					t.Fatal("error response disclosed the configured address")
				}
				return contents
			}

			anonymous := client(tls.Certificate{})
			require(anonymous, http.MethodGet, fallbackRoute, nil, http.StatusForbidden)
			deviceKey := ed25519Key(t)
			body, err := json.Marshal(map[string]string{"csr": createCSR(t, deviceKey)})
			if err != nil {
				t.Fatal(err)
			}
			contents := require(anonymous, http.MethodPost, enrollmentRoute, body, http.StatusOK)
			var fields map[string]string
			if err := json.Unmarshal(contents, &fields); err != nil || len(fields) != 2 {
				t.Fatalf("invalid enrollment response fields: %v", err)
			}
			leaf := parseLeaf(t, fields["certificate"])
			expires, err := time.Parse(time.RFC3339, fields["expiresAt"])
			if err != nil || !expires.Equal(leaf.NotAfter) || !strings.HasSuffix(fields["expiresAt"], "Z") {
				t.Fatal("invalid enrollment expiration field")
			}
			require(anonymous, http.MethodPost, renewalRoute, body, http.StatusForbidden)

			enrolled := client(tls.Certificate{Certificate: [][]byte{leaf.Raw}, PrivateKey: deviceKey})
			contents = require(enrolled, http.MethodGet, fallbackRoute, nil, http.StatusOK)
			var answer fallbackResponse
			if err := json.Unmarshal(contents, &answer); err != nil || answer.Host != canonicalHost ||
				len(answer.Addresses) != 1 || answer.Addresses[0] != testAddress || answer.Port != 18443 || answer.TTL != 30 {
				t.Fatalf("incorrect HTTPDNS response: %+v (%v)", answer, err)
			}
			require(enrolled, http.MethodGet, fallbackRoute+"&host="+canonicalHost, nil, http.StatusNotFound)
			renewed := require(enrolled, http.MethodPost, renewalRoute, body, http.StatusOK)
			var renewal deviceIdentity
			if err := json.Unmarshal(renewed, &renewal); err != nil {
				t.Fatal(err)
			}
			renewedLeaf := parseLeaf(t, renewal.Certificate)
			if renewedLeaf.Subject.CommonName != leaf.Subject.CommonName ||
				renewedLeaf.SerialNumber.Cmp(leaf.SerialNumber) == 0 ||
				!renewedLeaf.NotAfter.Equal(renewal.ExpiresAt) {
				t.Fatal("renewal did not preserve device identity under a fresh serial")
			}
			other, err := json.Marshal(map[string]string{"csr": createCSR(t, ed25519Key(t))})
			if err != nil {
				t.Fatal(err)
			}
			require(enrolled, http.MethodPost, renewalRoute, other, http.StatusForbidden)

			publicIssuer := deviceIssuer{signer: publicSigner, issuer: publicCA}
			wrongCert, err := publicIssuer.sign(deviceKey.Public().(ed25519.PublicKey), time.Now())
			if err != nil {
				t.Fatal(err)
			}
			untrusted := client(tls.Certificate{Certificate: [][]byte{parseLeaf(t, wrongCert.Certificate).Raw}, PrivateKey: deviceKey})
			if response, err := call(untrusted, http.MethodGet, fallbackRoute, nil); err == nil {
				response.Body.Close()
				t.Fatal("TLS accepted a client leaf chaining to the public CA")
			}
		})
	}
}

func handlerRequest(s *httpDNS, method, target, host, remote string, body io.Reader) *httptest.ResponseRecorder {
	request := httptest.NewRequest(method, target, body)
	request.Host = host
	request.RemoteAddr = remote
	request.TLS = &tls.ConnectionState{}
	request.Header.Set("X-Forwarded-For", "198.51.100.9")
	result := httptest.NewRecorder()
	s.ServeHTTP(result, request)
	return result
}

func TestStrictRoutingAndConfiguration(t *testing.T) {
	s := newHTTPDNS(deviceIssuer{}, netip.MustParseAddr(testAddress), nil, time.Now)
	remote := "192.0.2.1:9000"
	for _, check := range []struct{ method, target, host string }{
		{http.MethodPost, enrollmentRoute, canonicalHost + ":443"},
		{http.MethodPost, enrollmentRoute, canonicalHost + ":18443"},
		{http.MethodPost, enrollmentRoute, "fixture.invalid"},
		{http.MethodPost, enrollmentRoute + "?", canonicalHost},
		{http.MethodPost, "/v1/%65nroll", canonicalHost},
		{http.MethodPost, "/v1//enroll", canonicalHost},
		{http.MethodGet, "/v1/fallback?host=fixture.invalid", canonicalHost},
		{http.MethodGet, fallbackRoute + "&", canonicalHost},
		{http.MethodGet, fallbackRoute + "&unused=1", canonicalHost},
		{http.MethodHead, fallbackRoute, canonicalHost},
		{http.MethodGet, "https://" + canonicalHost + fallbackRoute, canonicalHost},
	} {
		if r := handlerRequest(s, check.method, check.target, check.host, remote, nil); r.Code != http.StatusNotFound {
			t.Fatalf("%s %s %s got %d", check.method, check.target, check.host, r.Code)
		}
	}
	path, err := validateAddresses("127.0.0.1:18445", "2001:db8::8", 18443)
	if err != nil || path.String() != "2001:db8::8" {
		t.Fatalf("valid configuration got %v: %v", path, err)
	}
	for _, address := range []string{"localhost", "::ffff:127.0.0.1", "::", "ff02::1", "fe80::8%en0"} {
		if _, err := validateAddresses(":18445", address, 18443); err == nil {
			t.Fatalf("accepted invalid address %q", address)
		}
	}
	if _, err := validateAddresses(":443", testAddress, 18443); err == nil {
		t.Fatal("accepted the wrong bootstrap port")
	}
	if _, err := validateAddresses(":18445", testAddress, 443); err == nil {
		t.Fatal("accepted the wrong origin port")
	}
}

func TestEnrollmentLimitsPerIPAndAcrossIPs(t *testing.T) {
	now := time.Now()
	s := newHTTPDNS(deviceIssuer{}, netip.MustParseAddr(testAddress), nil, func() time.Time { return now })
	s.authIP.total = 11
	attempt := func(remote, body string) *httptest.ResponseRecorder {
		return handlerRequest(s, http.MethodPost, sessionRoute, canonicalHost, remote, strings.NewReader(body))
	}
	for _, body := range []string{`{"csr":"x","code":"y","unexpected":1}`, "{} {}", strings.Repeat(" ", maxAuthRequest+1)} {
		if w := attempt("192.0.2.1:1024", body); w.Code != http.StatusBadRequest {
			t.Fatalf("malformed enrollment got %d", w.Code)
		}
	}
	for range 7 {
		if w := attempt("[::ffff:192.0.2.1]:1025", "{}"); w.Code != http.StatusBadRequest {
			t.Fatalf("request below limit got %d", w.Code)
		}
	}
	if w := attempt("192.0.2.1:1026", "{}"); w.Code != http.StatusTooManyRequests || w.Header().Get("Retry-After") != "60" {
		t.Fatalf("peer limit got %d with headers %v", w.Code, w.Header())
	}
	if w := attempt("192.0.2.2:1024", "{}"); w.Code != http.StatusBadRequest {
		t.Fatalf("unrelated IP got %d", w.Code)
	}
	if w := attempt("192.0.2.3:1024", "{}"); w.Code != http.StatusTooManyRequests {
		t.Fatalf("global limit got %d", w.Code)
	}
	now = now.Add(time.Minute)
	if w := attempt("192.0.2.1:1027", "{}"); w.Code != http.StatusBadRequest {
		t.Fatalf("reset limit got %d", w.Code)
	}
}

func TestLookupLimitsAndChecksExpiryOnExistingConnection(t *testing.T) {
	now := time.Now()
	issuer, signer := makeIssuer(t, now)
	a := deviceIssuer{issuer, signer}
	s := newHTTPDNS(a, netip.MustParseAddr(testAddress), nil, func() time.Time { return now })
	s.lookupLimit.perPeer = 2
	leaf := func() *x509.Certificate {
		result, err := a.sign(ed25519Key(t).Public().(ed25519.PublicKey), now)
		if err != nil {
			t.Fatal(err)
		}
		return parseLeaf(t, result.Certificate)
	}
	first := leaf()
	lookup := func(cert *x509.Certificate) *httptest.ResponseRecorder {
		request := httptest.NewRequest(http.MethodGet, fallbackRoute, nil)
		request.Host = canonicalHost
		request.TLS = &tls.ConnectionState{VerifiedChains: [][]*x509.Certificate{{cert, issuer}}}
		result := httptest.NewRecorder()
		s.ServeHTTP(result, request)
		return result
	}
	for _, want := range []int{http.StatusOK, http.StatusOK, http.StatusTooManyRequests} {
		if result := lookup(first); result.Code != want {
			t.Fatalf("certificate lookup got %d, want %d", result.Code, want)
		}
	}
	if result := lookup(leaf()); result.Code != http.StatusOK {
		t.Fatalf("independent certificate lookup got %d", result.Code)
	}
	now = first.NotAfter
	if result := lookup(first); result.Code != http.StatusForbidden || strings.Contains(result.Body.String(), testAddress) {
		t.Fatal("an expired certificate could still look up the address on an established connection")
	}
}

func TestParallelRenewalPreservesIdentityAndRateLimit(t *testing.T) {
	firstIssued := time.Now().UTC().Truncate(time.Second)
	issuer, signer := makeIssuerFor(t, firstIssued, 30*24*time.Hour)
	a := deviceIssuer{issuer, signer}
	deviceKey := ed25519Key(t)
	identity, err := a.sign(deviceKey.Public().(ed25519.PublicKey), firstIssued)
	if err != nil || !identity.ExpiresAt.Equal(firstIssued.Add(7*24*time.Hour)) {
		t.Fatalf("incorrect original certificate lifetime: %v", err)
	}
	first := parseLeaf(t, identity.Certificate)
	now := first.NotAfter.Add(-time.Hour)
	s := newHTTPDNS(a, netip.MustParseAddr(testAddress), nil, func() time.Time { return now })
	body := mustJSON(t, map[string]string{"csr": createCSR(t, deviceKey)})
	const parallelRequests = 12
	results := make(chan *httptest.ResponseRecorder, parallelRequests)
	var pending sync.WaitGroup
	for range parallelRequests {
		pending.Go(func() {
			request := httptest.NewRequest(http.MethodPost, renewalRoute, bytes.NewReader(body))
			request.Host = canonicalHost
			request.TLS = &tls.ConnectionState{VerifiedChains: [][]*x509.Certificate{{first, issuer}}}
			result := httptest.NewRecorder()
			s.ServeHTTP(result, request)
			results <- result
		})
	}
	pending.Wait()
	close(results)
	successes := 0
	serials := map[string]bool{first.SerialNumber.String(): true}
	for result := range results {
		if result.Code == http.StatusTooManyRequests {
			continue
		}
		var identity deviceIdentity
		if result.Code != http.StatusOK || json.Unmarshal(result.Body.Bytes(), &identity) != nil {
			t.Fatalf("renewal failed with status %d", result.Code)
		}
		leaf := parseLeaf(t, identity.Certificate)
		if !identity.ExpiresAt.Equal(now.Add(7*24*time.Hour)) || leaf.Subject.CommonName != first.Subject.CommonName ||
			!deviceKey.Public().(ed25519.PublicKey).Equal(leaf.PublicKey) || serials[leaf.SerialNumber.String()] {
			t.Fatal("renewal changed the device key or identity, reused a serial, or returned incorrect validity")
		}
		serials[leaf.SerialNumber.String()] = true
		successes++
	}
	if successes != s.renewalLimit.perPeer {
		t.Fatalf("got %d successful renewals under a limit of %d", successes, s.renewalLimit.perPeer)
	}
}
