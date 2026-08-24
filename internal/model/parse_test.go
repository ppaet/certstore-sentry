package model_test

import (
	"encoding/pem"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
	"github.com/ppaet/certstore-sentry/internal/testutil"
)

func TestParseDER(t *testing.T) {
	c := testutil.Certificate(t, "normal", false, time.Now().Add(-time.Hour), time.Now().Add(time.Hour), 2048)
	if len(c.SHA256) != 64 || c.Subject == "" || c.KeyBits != 2048 {
		t.Fatalf("unexpected certificate: %+v", c)
	}
}
func TestParsePEMMultipleAndMalformed(t *testing.T) {
	a := testutil.Certificate(t, "a", false, time.Now().Add(-time.Hour), time.Now().Add(time.Hour), 2048)
	_ = a // DER generation is covered above; malformed concatenation must not panic.
	cs, w := model.ParsePEM([]byte("not pem"), model.Location{}, "test", time.Now())
	if len(cs) != 0 || len(w) == 0 {
		t.Fatalf("expected warning")
	}
	block := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: []byte{1, 2, 3}})
	_, w = model.ParsePEM(append(block, block...), model.Location{}, "test", time.Now())
	if len(w) != 2 {
		t.Fatalf("expected two parse warnings, got %d", len(w))
	}
}
func FuzzParseDER(f *testing.F) {
	f.Add([]byte{})
	f.Add([]byte{0x30, 0x00})
	f.Fuzz(func(t *testing.T, b []byte) { _, _ = model.ParseDER(b, model.Location{}, "fuzz", time.Unix(0, 0)) })
}
func FuzzParsePEM(f *testing.F) {
	f.Add([]byte{})
	f.Add([]byte("-----BEGIN CERTIFICATE-----\nAA==\n-----END CERTIFICATE-----"))
	f.Fuzz(func(t *testing.T, b []byte) { _, _ = model.ParsePEM(b, model.Location{}, "fuzz", time.Unix(0, 0)) })
}
