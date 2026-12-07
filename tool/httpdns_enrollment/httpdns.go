package main

import (
	"bytes"
	"crypto/ed25519"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"errors"
	"net"
	"net/http"
	"net/netip"
	"strconv"
	"sync"
	"time"
)

const (
	canonicalHost = "link.zolmid.com"
	bootstrapPort = "18445"
	originPort    = 18443
	fallbackTTL   = 30

	enrollmentRoute = "/v1/enroll"
	sessionRoute    = "/v1/session"
	renewalRoute    = "/v1/renew"
	fallbackRoute   = "/v1/fallback?host=" + canonicalHost
)

type fallbackResponse struct {
	Host      string   `json:"host"`
	Addresses []string `json:"addresses"`
	Port      uint16   `json:"port"`
	TTL       int      `json:"ttl"`
}

type httpDNS struct {
	issuer       deviceIssuer
	address      netip.Addr
	upstream     *http.Client
	now          func() time.Time
	authIP       minuteLimit[netip.Addr]
	authSubject  minuteLimit[[32]byte]
	lookupLimit  minuteLimit[string]
	renewalLimit minuteLimit[string]
}

func newHTTPDNS(issuer deviceIssuer, address netip.Addr, upstream *http.Client, now func() time.Time) *httpDNS {
	return &httpDNS{
		issuer:       issuer,
		address:      address,
		upstream:     upstream,
		now:          now,
		authIP:       minuteLimit[netip.Addr]{perPeer: 10, total: 120},
		authSubject:  minuteLimit[[32]byte]{perPeer: 5, total: 120},
		lookupLimit:  minuteLimit[string]{perPeer: 20, total: 12000},
		renewalLimit: minuteLimit[string]{perPeer: 5, total: 120},
	}
}

func (s *httpDNS) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	if r.TLS == nil || (r.Host != canonicalHost && r.Host != canonicalHost+":"+bootstrapPort) {
		http.NotFound(w, r)
		return
	}
	switch {
	case r.Method == http.MethodPost && r.RequestURI == sessionRoute:
		s.session(w, r)
	case r.Method == http.MethodPost && r.RequestURI == enrollmentRoute:
		s.enroll(w, r)
	case r.Method == http.MethodPost && r.RequestURI == renewalRoute:
		s.renew(w, r)
	case r.Method == http.MethodGet && r.RequestURI == fallbackRoute:
		s.fallback(w, r)
	default:
		http.NotFound(w, r)
	}
}

func (s *httpDNS) fallback(w http.ResponseWriter, r *http.Request) {
	now := s.now()
	leaf := verifiedDevice(r.TLS, s.issuer.issuer, now)
	if leaf == nil {
		writeError(w, http.StatusForbidden, "device_certificate_required")
		return
	}
	if retry := s.lookupLimit.take(leaf.Subject.CommonName, now); retry > 0 {
		throttled(w, retry)
		return
	}
	writeJSON(w, http.StatusOK, fallbackResponse{
		Host:      canonicalHost,
		Addresses: []string{s.address.String()},
		Port:      originPort,
		TTL:       fallbackTTL,
	})
}

func (s *httpDNS) renew(w http.ResponseWriter, r *http.Request) {
	leaf := verifiedDevice(r.TLS, s.issuer.issuer, s.now())
	if leaf == nil {
		writeError(w, http.StatusForbidden, "device_certificate_required")
		return
	}
	if retry := s.renewalLimit.take(leaf.Subject.CommonName, s.now()); retry > 0 {
		throttled(w, retry)
		return
	}
	publicKey, err := readCSR(w, r)
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid_request")
		return
	}
	if !publicKey.Equal(leaf.PublicKey) {
		writeError(w, http.StatusForbidden, "device_key_mismatch")
		return
	}
	s.issue(w, publicKey)
}

func (s *httpDNS) issue(w http.ResponseWriter, publicKey ed25519.PublicKey) {
	identity, err := s.issuer.sign(publicKey, s.now())
	if err != nil {
		writeError(w, http.StatusServiceUnavailable, "certificate_unavailable")
		return
	}
	writeJSON(w, http.StatusOK, identity)
}

func verifiedDevice(state *tls.ConnectionState, issuer *x509.Certificate, now time.Time) *x509.Certificate {
	for _, chain := range state.VerifiedChains {
		if len(chain) != 2 || !chain[1].Equal(issuer) {
			continue
		}
		leaf := chain[0]
		key, ok := leaf.PublicKey.(ed25519.PublicKey)
		if ok && leaf.Subject.CommonName == deviceName(key) &&
			!leaf.IsCA && leaf.KeyUsage&x509.KeyUsageDigitalSignature != 0 &&
			len(leaf.ExtKeyUsage) == 1 && leaf.ExtKeyUsage[0] == x509.ExtKeyUsageClientAuth &&
			!now.Before(leaf.NotBefore) && now.Before(leaf.NotAfter) &&
			!now.Before(issuer.NotBefore) && now.Before(issuer.NotAfter) {
			return leaf
		}
	}
	return nil
}

func writeJSON(w http.ResponseWriter, status int, response any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(response)
}

func writeError(w http.ResponseWriter, status int, code string) {
	writeJSON(w, status, map[string]string{"error": code})
}

type minuteLimit[K comparable] struct {
	perPeer int
	total   int
	mu      sync.Mutex
	reset   time.Time
	count   int
	byPeer  map[K]int
}

func (l *minuteLimit[K]) take(peer K, now time.Time) time.Duration {
	l.mu.Lock()
	defer l.mu.Unlock()
	if !now.Before(l.reset) {
		l.reset = now.Add(time.Minute)
		l.count = 0
		l.byPeer = make(map[K]int)
	}
	if l.byPeer[peer] >= l.perPeer || l.count >= l.total {
		return l.reset.Sub(now)
	}
	l.byPeer[peer]++
	l.count++
	return 0
}

func throttled(w http.ResponseWriter, retry time.Duration) {
	seconds := (retry + time.Second - 1) / time.Second
	w.Header().Set("Retry-After", strconv.FormatInt(int64(seconds), 10))
	writeError(w, http.StatusTooManyRequests, "rate_limited")
}

func serverTLS(public tls.Certificate, issuer *x509.Certificate) (*tls.Config, error) {
	for index, der := range public.Certificate {
		cert, err := x509.ParseCertificate(der)
		if err != nil {
			return nil, errors.New("invalid public TLS certificate chain")
		}
		if bytes.Equal(cert.RawSubjectPublicKeyInfo, issuer.RawSubjectPublicKeyInfo) ||
			cert.CheckSignatureFrom(issuer) == nil {
			return nil, errors.New("public TLS certificate chain must be separate from the client CA")
		}
		if index == 0 && (cert.IsCA || cert.VerifyHostname(canonicalHost) != nil) {
			return nil, errors.New("public TLS leaf must include the canonical DNS name in its SAN")
		}
	}
	if len(public.Certificate) == 0 {
		return nil, errors.New("public TLS certificate chain is required")
	}
	clientCAs := x509.NewCertPool()
	clientCAs.AddCert(issuer)
	return &tls.Config{
		Certificates:           []tls.Certificate{public},
		MinVersion:             tls.VersionTLS12,
		ClientAuth:             tls.VerifyClientCertIfGiven,
		ClientCAs:              clientCAs,
		SessionTicketsDisabled: true,
	}, nil
}

func validateAddresses(listen, address string, port uint) (netip.Addr, error) {
	host, listenPort, err := net.SplitHostPort(listen)
	if err != nil || listenPort != bootstrapPort {
		return netip.Addr{}, errors.New("HTTPS listener must use port " + bootstrapPort)
	}
	if host != "" {
		if _, err := netip.ParseAddr(host); err != nil {
			return netip.Addr{}, errors.New("HTTPS listener requires a numeric bind address or all interfaces")
		}
	}
	ip, err := netip.ParseAddr(address)
	if err != nil || ip.Zone() != "" || !ip.Unmap().IsGlobalUnicast() || port != originPort {
		return netip.Addr{}, errors.New("origin requires a unicast IP and port " + strconv.Itoa(originPort))
	}
	return ip.Unmap(), nil
}
