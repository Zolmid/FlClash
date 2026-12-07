package main

import (
	"bytes"
	"crypto"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/base64"
	"encoding/hex"
	"encoding/pem"
	"errors"
	"math/big"
	"time"
)

const certificateLifetime = 7 * 24 * time.Hour

var errInvalidCSR = errors.New("invalid device certificate request or proof")

type deviceIdentity struct {
	Certificate string    `json:"certificate"`
	ExpiresAt   time.Time `json:"expiresAt"`
}

type deviceIssuer struct {
	issuer *x509.Certificate
	signer crypto.Signer
}

func csrPublicKey(encoded string) (ed25519.PublicKey, error) {
	der, err := base64.RawURLEncoding.Strict().DecodeString(encoded)
	if err != nil || base64.RawURLEncoding.EncodeToString(der) != encoded {
		return nil, errInvalidCSR
	}
	csr, err := x509.ParseCertificateRequest(der)
	if err != nil {
		return nil, errInvalidCSR
	}
	key, ok := csr.PublicKey.(ed25519.PublicKey)
	if !ok || csr.CheckSignature() != nil {
		return nil, errInvalidCSR
	}
	return key, nil
}

func deviceName(publicKey ed25519.PublicKey) string {
	digest := sha256.Sum256(publicKey)
	return "ZolNit enrolled installation " + hex.EncodeToString(digest[:16])
}

func (a deviceIssuer) sign(publicKey ed25519.PublicKey, now time.Time) (deviceIdentity, error) {
	if now.Before(a.issuer.NotBefore) || !now.Before(a.issuer.NotAfter) {
		return deviceIdentity{}, errors.New("client certificate issuer is outside its validity period")
	}
	now = now.UTC().Truncate(time.Second)
	chosenExpiry := now.Add(certificateLifetime)
	if a.issuer.NotAfter.Before(chosenExpiry) {
		chosenExpiry = a.issuer.NotAfter.UTC()
	}
	notBefore := now.Add(-time.Minute)
	if a.issuer.NotBefore.After(notBefore) {
		notBefore = a.issuer.NotBefore.UTC()
	}
	var serialBytes [16]byte
	if _, err := rand.Read(serialBytes[:]); err != nil {
		return deviceIdentity{}, err
	}
	serialBytes[0] |= 0x80
	serial := new(big.Int).SetBytes(serialBytes[:])
	leaf := &x509.Certificate{
		SerialNumber:          serial,
		Subject:               pkix.Name{CommonName: deviceName(publicKey)},
		NotBefore:             notBefore,
		NotAfter:              chosenExpiry,
		BasicConstraintsValid: true,
		KeyUsage:              x509.KeyUsageDigitalSignature,
		ExtKeyUsage:           []x509.ExtKeyUsage{x509.ExtKeyUsageClientAuth},
	}
	der, err := x509.CreateCertificate(rand.Reader, leaf, a.issuer, publicKey, a.signer)
	if err != nil {
		return deviceIdentity{}, err
	}
	signed, err := x509.ParseCertificate(der)
	if err != nil {
		return deviceIdentity{}, err
	}
	pool := x509.NewCertPool()
	pool.AddCert(a.issuer)
	if _, err := signed.Verify(x509.VerifyOptions{
		Roots: pool, CurrentTime: now, KeyUsages: []x509.ExtKeyUsage{x509.ExtKeyUsageClientAuth},
	}); err != nil {
		return deviceIdentity{}, err
	}
	cert := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: der})
	return deviceIdentity{Certificate: string(cert), ExpiresAt: signed.NotAfter.UTC()}, nil
}

func parseIssuer(certPEM, keyPEM []byte) (*x509.Certificate, crypto.Signer, error) {
	certBlock, certRest := pem.Decode(certPEM)
	keyBlock, keyRest := pem.Decode(keyPEM)
	if certBlock == nil || certBlock.Type != "CERTIFICATE" || len(bytes.TrimSpace(certRest)) != 0 ||
		keyBlock == nil || keyBlock.Type != "PRIVATE KEY" || len(bytes.TrimSpace(keyRest)) != 0 {
		return nil, nil, errors.New("expected one client CA certificate and one PKCS#8 key")
	}
	issuer, err := x509.ParseCertificate(certBlock.Bytes)
	if err != nil || !issuer.BasicConstraintsValid || !issuer.IsCA ||
		issuer.KeyUsage&x509.KeyUsageCertSign == 0 || len(issuer.UnhandledCriticalExtensions) != 0 {
		return nil, nil, errors.New("invalid client certificate authority")
	}
	key, err := x509.ParsePKCS8PrivateKey(keyBlock.Bytes)
	signer, ok := key.(crypto.Signer)
	if err != nil || !ok {
		return nil, nil, errors.New("invalid client CA signing key")
	}
	public, err := x509.MarshalPKIXPublicKey(signer.Public())
	if err != nil || !bytes.Equal(public, issuer.RawSubjectPublicKeyInfo) {
		return nil, nil, errors.New("client CA signing key does not match the certificate")
	}
	return issuer, signer, nil
}
