package baseline

import (
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"runtime"
	"sort"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

type Entry struct {
	Fingerprint string           `json:"fingerprint"`
	Subject     string           `json:"subject"`
	Issuer      string           `json:"issuer"`
	NotAfter    time.Time        `json:"not_after"`
	Locations   []model.Location `json:"locations"`
}
type File struct {
	SchemaVersion string    `json:"schema_version"`
	CreatedAt     time.Time `json:"created_at"`
	ToolVersion   string    `json:"tool_version"`
	Platform      string    `json:"platform"`
	Entries       []Entry   `json:"entries"`
	Digest        string    `json:"digest"`
}
type Change struct {
	Type        string `json:"type"`
	Fingerprint string `json:"fingerprint"`
	Detail      string `json:"detail"`
}

func Create(certs []model.Certificate, version string, now time.Time) File {
	b := File{SchemaVersion: model.SchemaVersion, CreatedAt: now.UTC(), ToolVersion: version, Platform: runtime.GOOS, Entries: make([]Entry, 0)}
	for _, c := range certs {
		locs := append([]model.Location(nil), c.Locations...)
		sort.Slice(locs, func(i, j int) bool { return locKey(locs[i]) < locKey(locs[j]) })
		b.Entries = append(b.Entries, Entry{c.SHA256, c.Subject, c.Issuer, c.NotAfter.UTC(), locs})
	}
	sort.Slice(b.Entries, func(i, j int) bool { return b.Entries[i].Fingerprint < b.Entries[j].Fingerprint })
	b.Digest = digest(b)
	return b
}
func digest(b File) string {
	b.Digest = ""
	raw, _ := json.Marshal(b)
	h := sha256.Sum256(raw)
	return hex.EncodeToString(h[:])
}
func Verify(b File) error {
	if b.SchemaVersion != model.SchemaVersion {
		return fmt.Errorf("unsupported baseline schema %q", b.SchemaVersion)
	}
	if b.Digest == "" || b.Digest != digest(b) {
		return fmt.Errorf("baseline digest mismatch")
	}
	return nil
}
func Write(path string, b File) error {
	if err := Verify(b); err != nil {
		return err
	}
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	f, err := os.CreateTemp(dir, ".baseline-*.tmp")
	if err != nil {
		return err
	}
	name := f.Name()
	defer os.Remove(name)
	if err = f.Chmod(0600); err == nil {
		var raw []byte
		raw, err = json.MarshalIndent(b, "", "  ")
		if err == nil {
			_, err = f.Write(append(raw, '\n'))
		}
	}
	if closeErr := f.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		return err
	}
	return replaceFile(name, path)
}
func Read(path string) (File, error) {
	var b File
	raw, err := os.ReadFile(path)
	if err != nil {
		return b, err
	}
	if err = json.Unmarshal(raw, &b); err != nil {
		return b, fmt.Errorf("parse baseline: %w", err)
	}
	if err = Verify(b); err != nil {
		return b, err
	}
	return b, nil
}
func Diff(old File, certs []model.Certificate) []Change {
	current := Create(certs, old.ToolVersion, old.CreatedAt)
	a := map[string]Entry{}
	b := map[string]Entry{}
	for _, e := range old.Entries {
		a[e.Fingerprint] = e
	}
	for _, e := range current.Entries {
		b[e.Fingerprint] = e
	}
	out := make([]Change, 0)
	for id, e := range b {
		if prev, ok := a[id]; !ok {
			out = append(out, Change{"added", id, "certificate is not in baseline"})
		} else if locationsJSON(prev.Locations) != locationsJSON(e.Locations) {
			out = append(out, Change{"location_or_trust_changed", id, "installation locations or trust state changed"})
		}
	}
	for id := range a {
		if _, ok := b[id]; !ok {
			out = append(out, Change{"removed", id, "baseline certificate was not observed"})
		}
	}
	sort.Slice(out, func(i, j int) bool {
		if out[i].Fingerprint == out[j].Fingerprint {
			return out[i].Type < out[j].Type
		}
		return out[i].Fingerprint < out[j].Fingerprint
	})
	return out
}
func locKey(l model.Location) string {
	return l.Platform + "\x00" + l.Scope + "\x00" + l.Store + "\x00" + l.Source + "\x00" + l.TrustStatus + fmt.Sprint(l.Distrusted)
}
func locationsJSON(x []model.Location) string { b, _ := json.Marshal(x); return string(b) }
