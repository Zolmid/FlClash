package main

import (
	"bytes"
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"

	"core/clientbundle"
)

const egressObservationURL = clientbundle.EgressObservationURL

func parseEgressObservation(body []byte, key []byte) (country, marker, code string) {
	if len(key) != 32 || bytes.Equal(key, make([]byte, 32)) {
		return "", "", "invalid_egress_key"
	}
	country, ip, code := clientbundle.ParseEgressCountry(body)
	if code != "" {
		return "", "", code
	}
	mac := hmac.New(sha256.New, key)
	_, _ = mac.Write([]byte("zolnit-egress-observation/eg1\x00" + egressObservationURL + "\x00" + ip.String()))
	return country, "eg1." + hex.EncodeToString(mac.Sum(nil)), ""
}
