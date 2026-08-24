package baseline

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestCreateWriteVerifyDiff(t *testing.T) {
	cert := model.Certificate{SHA256: "abc", Subject: "s", Issuer: "i", NotAfter: time.Now(), Locations: []model.Location{{Platform: "test", Store: "a", Scope: "machine"}}}
	b := Create([]model.Certificate{cert}, "test", time.Unix(1, 0))
	path := filepath.Join(t.TempDir(), "baseline.json")
	if err := Write(path, b); err != nil {
		t.Fatal(err)
	}
	read, err := Read(path)
	if err != nil {
		t.Fatal(err)
	}
	if got := Diff(read, nil); len(got) != 1 || got[0].Type != "removed" {
		t.Fatalf("unexpected diff %#v", got)
	}
	added := model.Certificate{SHA256: "new", Locations: []model.Location{{Store: "b"}}}
	if got := Diff(read, []model.Certificate{cert, added}); len(got) != 1 || got[0].Type != "added" {
		t.Fatalf("added diff %#v", got)
	}
	changed := cert
	changed.Locations = []model.Location{{Platform: "test", Store: "changed", Scope: "machine"}}
	if got := Diff(read, []model.Certificate{changed}); len(got) != 1 || got[0].Type != "location_or_trust_changed" {
		t.Fatalf("changed diff %#v", got)
	}
	raw, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	raw[len(raw)/2] ^= 1
	if err = os.WriteFile(path, raw, 0600); err != nil {
		t.Fatal(err)
	}
	if _, err = Read(path); err == nil {
		t.Fatal("tampering should fail closed")
	}
}
