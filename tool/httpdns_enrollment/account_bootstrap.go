package main

import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/sha256"
	"crypto/tls"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"net/netip"
	"regexp"
	"strings"
	"time"
	"unicode/utf8"
)

const (
	caddyOrigin  = "https://" + canonicalHost
	caddyAddress = "127.0.0.1:443"
	passwordPath = "/api/v1/passport/auth/login"
	totpPath     = "/api/v1/zolnit-security/login/totp"
	accountPath  = "/api/v1/user/info"

	maxAuthRequest  = 8 * 1024
	maxAuthResponse = 64 * 1024
)

var (
	errUpstream = errors.New("invalid upstream authentication response")
	bearerToken = regexp.MustCompile(`(?i)^Bearer [A-Za-z0-9._~+/-]+=*$`)
	totpFlow    = regexp.MustCompile(`^[A-Za-z0-9_-]{43}$`)
)

type sessionRequest struct {
	Mode        string          `json:"mode"`
	CSR         string          `json:"csr"`
	Credentials json.RawMessage `json:"credentials"`
}

type sessionResponse struct {
	Result   json.RawMessage `json:"result"`
	Identity *deviceIdentity `json:"identity,omitempty"`
}

type passwordCredentials struct {
	Email    string `json:"email"`
	Password string `json:"password"`
}

type totpCredentials struct {
	Flow string `json:"flow"`
	Code string `json:"code"`
}

type originResult struct {
	Status            string          `json:"status"`
	Error             json.RawMessage `json:"error"`
	Data              json.RawMessage `json:"data"`
	TwoFactorRequired bool            `json:"two_factor_required"`
}

func (s *httpDNS) session(w http.ResponseWriter, r *http.Request) {
	if !s.allowAuthIP(w, r) {
		return
	}
	var request sessionRequest
	if !readRequest(w, r, &request) {
		writeError(w, http.StatusBadRequest, "invalid_request")
		return
	}
	path, subject, credentials := sessionCredentials(request)
	publicKey, err := csrPublicKey(request.CSR)
	if path == "" || err != nil {
		writeError(w, http.StatusBadRequest, "invalid_request")
		return
	}
	if !s.allowAuthSubject(w, subject) {
		return
	}
	status, result, err := s.callCaddy(r.Context(), http.MethodPost, path, credentials, "")
	if err != nil {
		writeError(w, http.StatusBadGateway, "upstream_unavailable")
		return
	}
	response := sessionResponse{Result: result}
	if status >= 200 && status < 300 && authenticatedLogin(result) {
		if identity, err := s.issuer.sign(publicKey, s.now()); err == nil {
			response.Identity = &identity
		}
	}
	writeJSON(w, status, response)
}

func sessionCredentials(request sessionRequest) (path, subject string, credentials []byte) {
	reader := bytes.NewReader(request.Credentials)
	switch request.Mode {
	case "password":
		var body passwordCredentials
		if !decodeJSON(reader, &body) || strings.TrimSpace(body.Email) == "" || len(body.Email) > 320 ||
			body.Password == "" || len(body.Password) > 1024 {
			return "", "", nil
		}
		encoded, _ := json.Marshal(body)
		return passwordPath, "email:" + strings.ToLower(strings.TrimSpace(body.Email)), encoded
	case "totp":
		var body totpCredentials
		if !decodeJSON(reader, &body) || !totpFlow.MatchString(body.Flow) {
			return "", "", nil
		}
		body.Code = strings.TrimSpace(body.Code)
		if body.Code == "" || len(body.Code) > 32 {
			return "", "", nil
		}
		encoded, _ := json.Marshal(body)
		return totpPath, "flow:" + body.Flow, encoded
	default:
		return "", "", nil
	}
}

func (s *httpDNS) enroll(w http.ResponseWriter, r *http.Request) {
	if !s.allowAuthIP(w, r) {
		return
	}
	authorization := r.Header.Values("Authorization")
	if len(authorization) != 1 || !validBearer(authorization[0]) {
		writeError(w, http.StatusUnauthorized, "unauthenticated")
		return
	}
	publicKey, err := readCSR(w, r)
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid_request")
		return
	}
	if !s.allowAuthSubject(w, "bearer:"+authorization[0][len("Bearer "):]) {
		return
	}
	status, result, err := s.callCaddy(r.Context(), http.MethodGet, accountPath, nil, authorization[0])
	switch {
	case err != nil:
		writeError(w, http.StatusBadGateway, "upstream_unavailable")
	case status < 200 || status >= 300:
		writeError(w, status, "account_verification_rejected")
	case !authenticatedAccount(result):
		writeError(w, http.StatusForbidden, "account_verification_rejected")
	default:
		s.issue(w, publicKey)
	}
}

func validBearer(value string) bool {
	return len(value) <= 4096 && bearerToken.MatchString(value)
}

func successData(raw json.RawMessage) json.RawMessage {
	var result originResult
	if json.Unmarshal(raw, &result) != nil ||
		(result.Status != "" && result.Status != "success") ||
		result.TwoFactorRequired || (len(result.Error) != 0 && string(result.Error) != "null") {
		return nil
	}
	return result.Data
}

func authenticatedLogin(raw json.RawMessage) bool {
	var login struct {
		Authorization     string `json:"auth_data"`
		TwoFactorRequired bool   `json:"two_factor_required"`
	}
	return json.Unmarshal(successData(raw), &login) == nil &&
		!login.TwoFactorRequired && validBearer(login.Authorization)
}

func authenticatedAccount(raw json.RawMessage) bool {
	var account struct {
		Email string `json:"email"`
	}
	return json.Unmarshal(successData(raw), &account) == nil && strings.TrimSpace(account.Email) != ""
}

func decodeJSON(reader io.Reader, destination any) bool {
	decoder := json.NewDecoder(reader)
	decoder.DisallowUnknownFields()
	return decoder.Decode(destination) == nil && decoder.Decode(new(json.RawMessage)) == io.EOF
}

func readRequest(w http.ResponseWriter, r *http.Request, destination any) bool {
	body := http.MaxBytesReader(w, r.Body, maxAuthRequest)
	defer body.Close()
	return decodeJSON(body, destination)
}

func readCSR(w http.ResponseWriter, r *http.Request) (ed25519.PublicKey, error) {
	var request struct {
		CSR string `json:"csr"`
	}
	if !readRequest(w, r, &request) {
		return nil, errInvalidCSR
	}
	return csrPublicKey(request.CSR)
}

func (s *httpDNS) allowAuthIP(w http.ResponseWriter, r *http.Request) bool {
	peer, err := netip.ParseAddrPort(r.RemoteAddr)
	if err != nil {
		writeError(w, http.StatusServiceUnavailable, "authentication_unavailable")
		return false
	}
	// The direct listener has no trusted forwarding headers.
	if retry := s.authIP.take(peer.Addr().Unmap(), s.now()); retry > 0 {
		throttled(w, retry)
		return false
	}
	return true
}

func (s *httpDNS) allowAuthSubject(w http.ResponseWriter, subject string) bool {
	if retry := s.authSubject.take(sha256.Sum256([]byte(subject)), s.now()); retry > 0 {
		throttled(w, retry)
		return false
	}
	return true
}

func (s *httpDNS) callCaddy(ctx context.Context, method, path string, body []byte, bearer string) (int, json.RawMessage, error) {
	request, err := http.NewRequestWithContext(ctx, method, caddyOrigin+path, bytes.NewReader(body))
	if err != nil {
		return 0, nil, errUpstream
	}
	request.Header.Set("Accept", "application/json")
	request.Header.Set("Cache-Control", "no-store")
	request.Header.Set("User-Agent", "ZolNit-HTTPDNS/1")
	if len(body) != 0 {
		request.Header.Set("Content-Type", "application/json")
	}
	if path == totpPath {
		request.Header.Set("Origin", caddyOrigin)
	}
	if path == accountPath {
		request.Header.Set("Authorization", bearer)
	}
	response, err := s.upstream.Do(request)
	if err != nil {
		return 0, nil, errUpstream
	}
	defer response.Body.Close()
	if response.StatusCode < 200 || response.StatusCode > 599 ||
		response.StatusCode == http.StatusNoContent || response.StatusCode == http.StatusResetContent ||
		response.StatusCode == http.StatusNotModified {
		return 0, nil, errUpstream
	}
	payload, err := io.ReadAll(io.LimitReader(response.Body, maxAuthResponse+1))
	if err != nil || len(payload) > maxAuthResponse || !utf8.Valid(payload) || !json.Valid(payload) {
		return 0, nil, errUpstream
	}
	return response.StatusCode, payload, nil
}

func newCaddyClient() *http.Client {
	dialer := &net.Dialer{Timeout: 2 * time.Second, KeepAlive: 30 * time.Second}
	return &http.Client{
		Timeout: 4 * time.Second,
		Transport: &http.Transport{
			DialContext:            fixedCaddyDial(dialer.DialContext),
			TLSClientConfig:        &tls.Config{ServerName: canonicalHost, MinVersion: tls.VersionTLS12},
			TLSHandshakeTimeout:    2 * time.Second,
			ResponseHeaderTimeout:  3 * time.Second,
			MaxResponseHeaderBytes: 32 * 1024,
			MaxConnsPerHost:        24,
			MaxIdleConnsPerHost:    8,
			IdleConnTimeout:        30 * time.Second,
			DisableCompression:     true,
			ForceAttemptHTTP2:      true,
		},
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse },
	}
}

func fixedCaddyDial(dial func(context.Context, string, string) (net.Conn, error)) func(context.Context, string, string) (net.Conn, error) {
	return func(ctx context.Context, network, address string) (net.Conn, error) {
		if network != "tcp" || address != canonicalHost+":443" {
			return nil, errUpstream
		}
		return dial(ctx, network, caddyAddress)
	}
}
