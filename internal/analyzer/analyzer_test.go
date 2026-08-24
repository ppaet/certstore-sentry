package analyzer

import (
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestCoreRules(t *testing.T) {
	now := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	base := model.Certificate{SHA256: "a", Subject: "CN=s", Issuer: "CN=i", NotBefore: now.Add(-24 * time.Hour), NotAfter: now.Add(-time.Hour), SignatureAlgorithm: "MD5-RSA", PublicKeyAlgorithm: "RSA", KeyBits: 1024, Locations: []model.Location{{Store: "Disallowed", Distrusted: true}}, KeyUsage: []string{"cert_sign"}, SelfSigned: true}
	fs := Analyze([]model.Certificate{base}, Config{Now: now, ExpiringDays: 30, MaxValidityDays: 365})
	want := []string{"CSS001", "CSS003", "CSS005", "CSS008", "CSS009", "CSS010"}
	for _, id := range want {
		if !hasRule(fs, id) {
			t.Errorf("missing %s in %#v", id, fs)
		}
	}
}
func TestCrossCertificateRules(t *testing.T) {
	now := time.Now()
	a := model.Certificate{SHA256: "a", Subject: "same", NotBefore: now, NotAfter: now.Add(time.Hour)}
	b := a
	b.SHA256 = "b"
	fs := Analyze([]model.Certificate{a, b}, Config{Now: now})
	if !hasRule(fs, "CSS012") {
		t.Fatal("expected subject collision")
	}
}

func TestRemainingRules(t *testing.T) {
	now := time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	base := model.Certificate{SHA256: "x", Subject: "s", Issuer: "i", NotBefore: now.Add(-time.Hour), NotAfter: now.Add(100 * 24 * time.Hour), SignatureAlgorithm: "SHA256-RSA", PublicKeyAlgorithm: "RSA", KeyBits: 2048, Locations: []model.Location{{Store: "normal"}}}
	cases := []struct {
		id     string
		mutate func(*model.Certificate)
	}{
		{"CSS002", func(c *model.Certificate) { c.NotBefore = now.Add(time.Hour) }},
		{"CSS004", func(c *model.Certificate) { c.SignatureAlgorithm = "SHA1-RSA" }},
		{"CSS006", func(c *model.Certificate) { c.PublicKeyAlgorithm = "ECDSA"; c.KeyBits = 160; c.Curve = "weak" }},
		{"CSS007", func(c *model.Certificate) { c.IsCA = true; c.BasicConstraintsValid = false }},
		{"CSS011", func(c *model.Certificate) { c.Locations = []model.Location{{Store: "a"}, {Store: "b"}, {Store: "c"}} }},
		{"CSS013", func(c *model.Certificate) { c.NotAfter = now.Add(10 * 24 * time.Hour) }},
		{"CSS014", func(c *model.Certificate) { c.NotBefore = now.Add(-1000 * 24 * time.Hour) }},
		{"CSS015", func(c *model.Certificate) { c.ParseError = "bad extension" }},
	}
	for _, tc := range cases {
		t.Run(tc.id, func(t *testing.T) {
			c := base
			tc.mutate(&c)
			if !hasRule(Analyze([]model.Certificate{c}, Config{Now: now, ExpiringDays: 30, MaxValidityDays: 365}), tc.id) {
				t.Fatalf("missing %s", tc.id)
			}
		})
	}
}
func hasRule(fs []model.Finding, id string) bool {
	for _, f := range fs {
		if f.RuleID == id {
			return true
		}
	}
	return false
}

func TestScore(t *testing.T) {
	score, level := Score([]model.Finding{{Severity: "low"}, {Severity: "high"}}, map[string]int{"low": 5, "high": 50})
	if score != 50 || level != "high" {
		t.Fatalf("score=%d level=%s", score, level)
	}
	score, level = Score([]model.Finding{{Severity: "critical"}, {Severity: "critical"}}, nil)
	if score != 100 || level != "critical" {
		t.Fatalf("score=%d level=%s", score, level)
	}
}
