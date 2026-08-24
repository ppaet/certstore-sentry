package testutil

import (
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"crypto/x509/pkix"
	"math/big"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func Certificate(t *testing.T, subject string, isCA bool, notBefore, notAfter time.Time, bits int) model.Certificate {
	t.Helper()
	der := DERCertificate(t, subject, isCA, notBefore, notAfter, bits)
	c, err := model.ParseDER(der, model.Location{Platform: "test", Store: "fixture", Scope: "test"}, "test", time.Now())
	if err != nil {
		t.Fatal(err)
	}
	return c
}

func DERCertificate(t *testing.T, subject string, isCA bool, notBefore, notAfter time.Time, bits int) []byte {
	t.Helper()
	key, err := rsa.GenerateKey(rand.Reader, bits)
	if err != nil {
		t.Fatal(err)
	}
	tmpl := &x509.Certificate{SerialNumber: big.NewInt(time.Now().UnixNano()), Subject: pkix.Name{CommonName: subject}, Issuer: pkix.Name{CommonName: subject}, NotBefore: notBefore, NotAfter: notAfter, IsCA: isCA, BasicConstraintsValid: true, KeyUsage: x509.KeyUsageDigitalSignature}
	if isCA {
		tmpl.KeyUsage |= x509.KeyUsageCertSign
	}
	der, err := x509.CreateCertificate(rand.Reader, tmpl, tmpl, &key.PublicKey, key)
	if err != nil {
		t.Fatal(err)
	}
	return der
}
