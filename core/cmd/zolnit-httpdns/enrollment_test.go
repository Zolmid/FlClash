package main

import (
	"crypto"
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"crypto/rand"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/base64"
	"encoding/pem"
	"math/big"
	"testing"
	"time"
)

func makeIssuer(t *testing.T, now time.Time) (*x509.Certificate, crypto.Signer) {
	t.Helper()
	return makeIssuerFor(t, now, 2*time.Hour)
}

func makeIssuerFor(t *testing.T, now time.Time, lifetime time.Duration) (*x509.Certificate, crypto.Signer) {
	t.Helper()
	key, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	template := &x509.Certificate{
		SerialNumber:          big.NewInt(1),
		Subject:               pkix.Name{CommonName: "Local test CA"},
		NotBefore:             now.Add(-time.Hour),
		NotAfter:              now.Add(lifetime),
		BasicConstraintsValid: true,
		IsCA:                  true,
		KeyUsage:              x509.KeyUsageCertSign,
	}
	return signFixture(t, template, template, key.Public(), key), key
}

func signFixture(t *testing.T, template, parent *x509.Certificate, public crypto.PublicKey, key crypto.Signer) *x509.Certificate {
	t.Helper()
	der, err := x509.CreateCertificate(rand.Reader, template, parent, public, key)
	if err != nil {
		t.Fatal(err)
	}
	cert, err := x509.ParseCertificate(der)
	if err != nil {
		t.Fatal(err)
	}
	return cert
}

func ed25519Key(t *testing.T) ed25519.PrivateKey {
	t.Helper()
	_, key, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	return key
}

func createCSR(t *testing.T, signer crypto.Signer) string {
	t.Helper()
	der, err := x509.CreateCertificateRequest(rand.Reader, &x509.CertificateRequest{
		Subject:  pkix.Name{CommonName: "Caller-provided fixture"},
		DNSNames: []string{"fixture.invalid"},
	}, signer)
	if err != nil {
		t.Fatal(err)
	}
	return base64.RawURLEncoding.EncodeToString(der)
}

func parseLeaf(t *testing.T, certificate string) *x509.Certificate {
	t.Helper()
	block, rest := pem.Decode([]byte(certificate))
	if block == nil || block.Type != "CERTIFICATE" || len(rest) != 0 {
		t.Fatal("expected exactly one client leaf certificate")
	}
	leaf, err := x509.ParseCertificate(block.Bytes)
	if err != nil {
		t.Fatal(err)
	}
	return leaf
}

func TestEnrollmentBindsEd25519CSRAndReturnsClampedExpiry(t *testing.T) {
	now := time.Date(2026, 12, 7, 8, 0, 0, 450, time.UTC)
	issuer, signer := makeIssuer(t, now)
	a := deviceIssuer{issuer, signer}
	deviceKey := ed25519Key(t)
	signedCSR := createCSR(t, deviceKey)
	der, _ := base64.RawURLEncoding.DecodeString(signedCSR)
	der[len(der)-1] ^= 1
	p256, err := ecdsa.GenerateKey(elliptic.P256(), rand.Reader)
	if err != nil {
		t.Fatal(err)
	}
	for _, invalid := range []string{"malformed CSR", signedCSR + "=", base64.RawURLEncoding.EncodeToString(der), createCSR(t, p256)} {
		if _, err := csrPublicKey(invalid); err == nil {
			t.Fatal("accepted invalid or unsupported CSR")
		}
	}
	publicKey, err := csrPublicKey(signedCSR)
	if err != nil || !publicKey.Equal(deviceKey.Public()) {
		t.Fatalf("could not recover the Ed25519 key: %v", err)
	}
	response, err := a.sign(publicKey, now)
	if err != nil {
		t.Fatal(err)
	}
	leaf := parseLeaf(t, response.Certificate)
	if !publicKey.Equal(leaf.PublicKey) || leaf.IsCA || len(leaf.DNSNames) != 0 ||
		leaf.Subject.CommonName != deviceName(publicKey) ||
		leaf.KeyUsage != x509.KeyUsageDigitalSignature || len(leaf.ExtKeyUsage) != 1 ||
		leaf.ExtKeyUsage[0] != x509.ExtKeyUsageClientAuth {
		t.Fatal("unexpected client leaf constraints")
	}
	if !response.ExpiresAt.Equal(issuer.NotAfter) || !response.ExpiresAt.Equal(leaf.NotAfter) ||
		!leaf.NotBefore.Equal(now.Truncate(time.Second).Add(-time.Minute)) {
		t.Fatal("certificate validity and enrollment response disagree")
	}
	if _, err := a.sign(publicKey, issuer.NotAfter); err == nil {
		t.Fatal("signed with an expired issuer")
	}
}

func TestParseIssuerRequiresMatchingClientCA(t *testing.T) {
	issuer, signer := makeIssuer(t, time.Now())
	cert := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: issuer.Raw})
	keyPEM := func(signer crypto.Signer) []byte {
		t.Helper()
		der, err := x509.MarshalPKCS8PrivateKey(signer)
		if err != nil {
			t.Fatal(err)
		}
		return pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: der})
	}
	ca, loaded, err := parseIssuer(cert, keyPEM(signer))
	if err != nil || !ca.Equal(issuer) || !signer.Public().(*ecdsa.PublicKey).Equal(loaded.Public()) {
		t.Fatalf("could not load matching CA: %v", err)
	}
	if _, _, err := parseIssuer(cert, keyPEM(ed25519Key(t))); err == nil {
		t.Fatal("accepted unrelated CA signing key")
	}
}
