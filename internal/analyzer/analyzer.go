package analyzer

import (
	"fmt"
	"sort"
	"strings"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

type Config struct {
	ExpiringDays, MaxValidityDays int
	Now                           time.Time
}

func Analyze(certs []model.Certificate, cfg Config) []model.Finding {
	if cfg.Now.IsZero() {
		cfg.Now = time.Now()
	}
	if cfg.ExpiringDays <= 0 {
		cfg.ExpiringDays = 30
	}
	if cfg.MaxValidityDays <= 0 {
		cfg.MaxValidityDays = 8250
	}
	out := make([]model.Finding, 0)
	for _, c := range certs {
		add := func(id, title, severity, fact, risk, review string, e map[string]any) {
			out = append(out, model.Finding{RuleID: id, Title: title, Severity: severity, Confidence: "high", Fact: fact, Risk: risk, Evidence: e, Fingerprint: c.SHA256, Locations: c.Locations, Review: review, Suppressible: true})
		}
		if c.ParseError != "" {
			add("CSS015", "Certificate parse anomaly", "medium", c.ParseError, "Malformed certificates can hide metadata or break consumers.", "Inspect the original public certificate with an independent parser.", nil)
			continue
		}
		if cfg.Now.After(c.NotAfter) {
			sev := "medium"
			if explicitlyDistrusted(c) {
				sev = "low"
			}
			add("CSS001", "Expired certificate", sev, fmt.Sprintf("Certificate expired at %s", c.NotAfter.Format(time.RFC3339)), "Expired credentials may fail validation or indicate stale trust material.", "Confirm whether the installation is still required.", map[string]any{"not_after": c.NotAfter})
		} else if cfg.Now.Add(time.Duration(cfg.ExpiringDays) * 24 * time.Hour).After(c.NotAfter) {
			add("CSS013", "Certificate expires soon", "low", fmt.Sprintf("Certificate expires within %d days", cfg.ExpiringDays), "Unexpected expiry can cause service disruption.", "Identify the owner and renewal plan.", map[string]any{"not_after": c.NotAfter, "threshold_days": cfg.ExpiringDays})
		}
		if cfg.Now.Before(c.NotBefore) {
			add("CSS002", "Certificate not yet valid", "medium", fmt.Sprintf("Certificate becomes valid at %s", c.NotBefore.Format(time.RFC3339)), "Premature installation may reflect clock or deployment problems.", "Check system time and deployment intent.", map[string]any{"not_before": c.NotBefore})
		}
		sig := strings.ToUpper(c.SignatureAlgorithm)
		if strings.Contains(sig, "MD2") || strings.Contains(sig, "MD4") || strings.Contains(sig, "MD5") {
			add("CSS003", "Weak signature algorithm", "high", "Certificate uses "+c.SignatureAlgorithm, "Collision-broken signatures may not provide authentic integrity.", "Replace the certificate and verify its chain.", map[string]any{"signature_algorithm": c.SignatureAlgorithm})
		} else if strings.Contains(sig, "SHA1") {
			sev := "medium"
			if c.IsCA && c.SelfSigned && systemRoot(c) {
				sev = "low"
			}
			add("CSS004", "SHA-1 signature", sev, "Certificate uses SHA-1 signature", "SHA-1 collision resistance is deprecated.", "Confirm platform policy and plan replacement.", map[string]any{"signature_algorithm": c.SignatureAlgorithm})
		}
		if strings.EqualFold(c.PublicKeyAlgorithm, "RSA") && c.KeyBits > 0 && c.KeyBits < 2048 {
			add("CSS005", "Weak RSA key", "high", fmt.Sprintf("RSA key is %d bits", c.KeyBits), "Short RSA keys are vulnerable to practical advances in factoring.", "Replace with RSA 2048+ or a suitable modern key.", map[string]any{"key_bits": c.KeyBits})
		}
		if strings.EqualFold(c.PublicKeyAlgorithm, "ECDSA") && c.KeyBits > 0 && c.KeyBits < 224 {
			add("CSS006", "Weak EC parameters", "high", fmt.Sprintf("EC key is %d bits (%s)", c.KeyBits, c.Curve), "Small elliptic curves may provide inadequate security.", "Replace with a platform-supported modern curve.", map[string]any{"key_bits": c.KeyBits, "curve": c.Curve})
		}
		if c.IsCA && !c.BasicConstraintsValid {
			add("CSS007", "CA basic constraints invalid", "high", "Certificate is treated as CA without valid Basic Constraints", "Incorrect CA constraints can undermine path validation.", "Inspect extensions and issuance policy.", nil)
		}
		if !c.IsCA && contains(c.KeyUsage, "cert_sign") {
			add("CSS008", "Non-CA can sign certificates", "high", "Non-CA certificate asserts keyCertSign usage", "Inconsistent constraints may be mishandled by consumers.", "Reissue with consistent Basic Constraints and Key Usage.", nil)
		}
		if c.SelfSigned && !c.IsCA {
			add("CSS009", "Self-signed end-entity certificate", "medium", "End-entity certificate is self-signed", "Trust depends on local installation rather than a verified issuer chain.", "Confirm the owner and intended trust scope.", nil)
		}
		if explicitlyDistrusted(c) {
			add("CSS010", "Certificate explicitly distrusted", "high", "Certificate is installed in an explicit distrust store", "Use of an explicitly distrusted certificate may violate local security policy.", "Check why it is present and whether another location trusts it.", nil)
		}
		if len(c.Locations) > 2 {
			add("CSS011", "Certificate in multiple trust scopes", "low", fmt.Sprintf("Certificate has %d installation locations", len(c.Locations)), "Unexpected duplication can broaden trust or obscure ownership.", "Review every installation location.", map[string]any{"location_count": len(c.Locations)})
		}
		if c.NotAfter.Sub(c.NotBefore) > time.Duration(cfg.MaxValidityDays)*24*time.Hour {
			add("CSS014", "Unusually long validity", "low", fmt.Sprintf("Validity is %.0f days", c.NotAfter.Sub(c.NotBefore).Hours()/24), "Long-lived credentials increase exposure and complicate lifecycle control.", "Confirm the lifetime is policy-approved.", nil)
		}
	}
	bySubject := map[string]map[string]bool{}
	byCert := map[string]model.Certificate{}
	for _, c := range certs {
		if bySubject[c.Subject] == nil {
			bySubject[c.Subject] = map[string]bool{}
		}
		bySubject[c.Subject][c.SHA256] = true
		byCert[c.SHA256] = c
	}
	for subject, ids := range bySubject {
		if subject == "" || len(ids) < 2 {
			continue
		}
		for id := range ids {
			c := byCert[id]
			out = append(out, model.Finding{RuleID: "CSS012", Title: "Subject uses multiple certificates", Severity: "low", Confidence: "medium", Fact: fmt.Sprintf("Subject appears with %d distinct fingerprints", len(ids)), Risk: "Multiple keys for one identity may be legitimate rotation or unexpected issuance.", Evidence: map[string]any{"subject": subject, "count": len(ids)}, Fingerprint: id, Locations: c.Locations, Review: "Compare issuers, keys, validity, and deployment ownership.", Suppressible: true})
		}
	}
	sort.Slice(out, func(i, j int) bool {
		if out[i].Fingerprint == out[j].Fingerprint {
			return out[i].RuleID < out[j].RuleID
		}
		return out[i].Fingerprint < out[j].Fingerprint
	})
	return out
}

func Score(findings []model.Finding, weights map[string]int) (int, string) {
	if len(weights) == 0 {
		weights = map[string]int{"info": 0, "low": 5, "medium": 25, "high": 60, "critical": 100}
	}
	score := 0
	for _, f := range findings {
		if weights[f.Severity] > score {
			score = weights[f.Severity]
		}
	}
	if score > 100 {
		score = 100
	}
	level := "info"
	switch {
	case score >= 80:
		level = "critical"
	case score >= 50:
		level = "high"
	case score >= 20:
		level = "medium"
	case score > 0:
		level = "low"
	}
	return score, level
}

func contains(xs []string, s string) bool {
	for _, x := range xs {
		if x == s {
			return true
		}
	}
	return false
}
func explicitlyDistrusted(c model.Certificate) bool {
	for _, l := range c.Locations {
		if l.Distrusted || strings.EqualFold(l.TrustStatus, "distrusted") {
			return true
		}
	}
	return false
}
func systemRoot(c model.Certificate) bool {
	for _, l := range c.Locations {
		if strings.Contains(strings.ToLower(l.Store), "root") {
			return true
		}
	}
	return false
}
