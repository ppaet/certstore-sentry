//go:build linux

package collector

import (
	"context"
	"encoding/pem"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/testutil"
)

func TestReadLinuxSymlinkAndLoop(t *testing.T) {
	dir := t.TempDir()
	der := testutil.DERCertificate(t, "linux", true, time.Now().Add(-time.Hour), time.Now().Add(time.Hour), 2048)
	target := filepath.Join(dir, "cert.pem")
	if err := os.WriteFile(target, pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: der}), 0600); err != nil {
		t.Fatal(err)
	}
	link := filepath.Join(dir, "link.pem")
	if err := os.Symlink(target, link); err != nil {
		t.Skip(err)
	}
	cfg := config.Default()
	cs, w := readLinuxFile(context.Background(), linuxRoot{path: link, store: "custom", sourceType: "certificate_file"}, cfg, map[string]bool{}, false)
	if len(cs) != 1 || len(w) != 0 {
		t.Fatalf("certs=%d warnings=%v", len(cs), w)
	}
	a := filepath.Join(dir, "a")
	b := filepath.Join(dir, "b")
	if err := os.Symlink(b, a); err != nil {
		t.Fatal(err)
	}
	if err := os.Symlink(a, b); err != nil {
		t.Fatal(err)
	}
	_, w = readLinuxFile(context.Background(), linuxRoot{path: a}, cfg, map[string]bool{}, false)
	if len(w) == 0 {
		t.Fatal("symlink loop should produce warning")
	}
}
