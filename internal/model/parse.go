package model

import (
	"bytes"
	"crypto/ecdsa"
	"crypto/rsa"
	"crypto/sha1" // SHA-1 is retained only as a compatibility identifier.
	"crypto/sha256"
	"crypto/x509"
	"encoding/hex"
	"encoding/pem"
	"fmt"
	"net"
	"strings"
	"time"
)

const MaxCertificateBytes = 4 << 20

func ParseDER(der []byte, loc Location, collector string, now time.Time) (Certificate, error) {
	if len(der) == 0 || len(der) > MaxCertificateBytes {
		return Certificate{}, fmt.Errorf("certificate size %d outside allowed range", len(der))
	}
	x, err := x509.ParseCertificate(der)
	if err != nil {
		return Certificate{}, fmt.Errorf("parse x509: %w", err)
	}
	h256 := sha256.Sum256(der)
	h1 := sha1.Sum(der)
	c := Certificate{
		SHA256: hex.EncodeToString(h256[:]), SHA1: hex.EncodeToString(h1[:]), DERHash: hex.EncodeToString(h256[:]),
		Subject: x.Subject.String(), Issuer: x.Issuer.String(), SerialNumber: x.SerialNumber.Text(16),
		SubjectKeyID: hex.EncodeToString(x.SubjectKeyId), AuthorityKeyID: hex.EncodeToString(x.AuthorityKeyId),
		NotBefore: x.NotBefore.UTC(), NotAfter: x.NotAfter.UTC(), SignatureAlgorithm: x.SignatureAlgorithm.String(),
		PublicKeyAlgorithm: x.PublicKeyAlgorithm.String(), BasicConstraintsValid: x.BasicConstraintsValid,
		IsCA: x.IsCA, KeyUsage: keyUsageNames(x.KeyUsage), ExtendedKeyUsage: extKeyUsageNames(x.ExtKeyUsage),
		DNSNames: x.DNSNames, EmailAddresses: x.EmailAddresses, Locations: []Location{loc}, Collector: collector,
		CollectedAt: now.UTC(),
	}
	for _, ip := range x.IPAddresses {
		c.IPAddresses = append(c.IPAddresses, ip.String())
	}
	for _, u := range x.URIs {
		c.URIs = append(c.URIs, u.String())
	}
	switch k := x.PublicKey.(type) {
	case *rsa.PublicKey:
		c.KeyBits = k.N.BitLen()
	case *ecdsa.PublicKey:
		c.KeyBits = k.Curve.Params().BitSize
		c.Curve = k.Curve.Params().Name
	}
	c.SelfSigned = x.Subject.String() == x.Issuer.String() && x.CheckSignatureFrom(x) == nil
	return c, nil
}

func ParseFailure(data []byte, loc Location, collector string, now time.Time, parseErr error) Certificate {
	h256 := sha256.Sum256(data)
	h1 := sha1.Sum(data)
	return Certificate{SHA256: hex.EncodeToString(h256[:]), SHA1: hex.EncodeToString(h1[:]), DERHash: hex.EncodeToString(h256[:]), Locations: []Location{loc}, Collector: collector, CollectedAt: now.UTC(), ParseError: parseErr.Error()}
}

func ParsePEM(data []byte, loc Location, collector string, now time.Time) ([]Certificate, []string) {
	if len(data) > MaxCertificateBytes*16 {
		return nil, []string{"PEM input exceeds size limit"}
	}
	var out []Certificate
	var warnings []string
	for len(bytes.TrimSpace(data)) > 0 {
		block, rest := pem.Decode(data)
		if block == nil {
			warnings = append(warnings, "unparseable trailing PEM data")
			break
		}
		data = rest
		if block.Type != "CERTIFICATE" {
			continue
		}
		c, err := ParseDER(block.Bytes, loc, collector, now)
		if err != nil {
			warnings = append(warnings, err.Error())
			out = append(out, ParseFailure(block.Bytes, loc, collector, now, err))
			continue
		}
		c.PEM = string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: block.Bytes}))
		out = append(out, c)
	}
	return out, warnings
}

func keyUsageNames(v x509.KeyUsage) []string {
	items := []struct {
		bit  x509.KeyUsage
		name string
	}{{x509.KeyUsageDigitalSignature, "digital_signature"}, {x509.KeyUsageContentCommitment, "content_commitment"}, {x509.KeyUsageKeyEncipherment, "key_encipherment"}, {x509.KeyUsageDataEncipherment, "data_encipherment"}, {x509.KeyUsageKeyAgreement, "key_agreement"}, {x509.KeyUsageCertSign, "cert_sign"}, {x509.KeyUsageCRLSign, "crl_sign"}, {x509.KeyUsageEncipherOnly, "encipher_only"}, {x509.KeyUsageDecipherOnly, "decipher_only"}}
	var r []string
	for _, i := range items {
		if v&i.bit != 0 {
			r = append(r, i.name)
		}
	}
	return r
}

func extKeyUsageNames(v []x509.ExtKeyUsage) []string {
	var r []string
	for _, x := range v {
		names := map[x509.ExtKeyUsage]string{
			x509.ExtKeyUsageAny: "any", x509.ExtKeyUsageServerAuth: "server_auth", x509.ExtKeyUsageClientAuth: "client_auth",
			x509.ExtKeyUsageCodeSigning: "code_signing", x509.ExtKeyUsageEmailProtection: "email_protection",
			x509.ExtKeyUsageTimeStamping: "time_stamping", x509.ExtKeyUsageOCSPSigning: "ocsp_signing",
		}
		if name, ok := names[x]; ok {
			r = append(r, name)
		} else {
			r = append(r, fmt.Sprintf("usage_%d", x))
		}
	}
	return r
}

func IsValidFingerprint(s string) bool {
	s = strings.ReplaceAll(strings.ReplaceAll(s, ":", ""), "-", "")
	if len(s) != 64 {
		return false
	}
	_, err := hex.DecodeString(s)
	return err == nil
}

func NormalizeFingerprint(s string) string {
	return strings.ToLower(strings.ReplaceAll(strings.ReplaceAll(s, ":", ""), "-", ""))
}

func ParseIP(s string) string {
	if ip := net.ParseIP(s); ip != nil {
		return ip.String()
	}
	return ""
}
