package main

import (
	"crypto/tls"
	"errors"
	"flag"
	"fmt"
	"net/http"
	"os"
	"time"
)

func runServe(args []string) error {
	flags := flag.NewFlagSet("serve", flag.ContinueOnError)
	listen := flags.String("listen", "127.0.0.1:"+bootstrapPort, "HTTPS listener")
	ca := flags.String("client-ca", "", "dedicated client CA certificate PEM")
	caKey := flags.String("client-ca-key", "", "dedicated client CA PKCS#8 key PEM")
	cert := flags.String("tls-cert", "", "public TLS certificate chain with a SAN for "+canonicalHost)
	key := flags.String("tls-key", "", "public TLS key PEM")
	origin := flags.String("origin", "", "HTTPS origin IP")
	port := flags.Uint("origin-port", originPort, "fixed HTTPS origin port")
	if err := flags.Parse(args); err != nil {
		return err
	}
	if *ca == "" || *caKey == "" || *cert == "" || *key == "" || flags.NArg() != 0 {
		return errors.New("serve requires client CA and public TLS paths")
	}
	address, err := validateAddresses(*listen, *origin, *port)
	if err != nil {
		return err
	}
	caPEM, err := os.ReadFile(*ca)
	if err != nil {
		return err
	}
	keyPEM, err := os.ReadFile(*caKey)
	if err != nil {
		return err
	}
	defer clear(keyPEM)
	issuer, signer, err := parseIssuer(caPEM, keyPEM)
	if err != nil {
		return err
	}
	public, err := tls.LoadX509KeyPair(*cert, *key)
	if err != nil {
		return err
	}
	settings, err := serverTLS(public, issuer)
	if err != nil {
		return err
	}
	upstream := newCaddyClient()
	defer upstream.CloseIdleConnections()
	server := &http.Server{
		Addr:              *listen,
		Handler:           newHTTPDNS(deviceIssuer{issuer, signer}, address, upstream, time.Now),
		TLSConfig:         settings,
		ReadHeaderTimeout: 4 * time.Second,
		ReadTimeout:       6 * time.Second,
		WriteTimeout:      12 * time.Second,
		IdleTimeout:       15 * time.Second,
		MaxHeaderBytes:    12 * 1024,
	}
	return server.ListenAndServeTLS("", "")
}

func run(args []string) error {
	if len(args) > 0 && args[0] == "serve" {
		return runServe(args[1:])
	}
	return errors.New("expected serve")
}

func main() {
	if err := run(os.Args[1:]); err != nil && !errors.Is(err, flag.ErrHelp) {
		_, _ = fmt.Fprintln(os.Stderr, "httpdns enrollment:", err)
		os.Exit(1)
	}
}
