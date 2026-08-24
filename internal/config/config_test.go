package config

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestRepositoryConfigsLoad(t *testing.T) {
	for _, name := range []string{"example.yaml", "local.yaml", "remote-https.example.yaml"} {
		if _, err := Load(filepath.Join("..", "..", "configs", name)); err != nil {
			t.Fatalf("load %s: %v", name, err)
		}
	}
}

func TestCORSOriginsMustBeExactHTTPOrigins(t *testing.T) {
	for _, origin := range []string{"*", "https://example.com/path", "file://example", "https://user@example.com"} {
		path := filepath.Join(t.TempDir(), "config.yaml")
		contents := "api:\n  allowed_origins:\n    - \"" + origin + "\"\n"
		if err := os.WriteFile(path, []byte(contents), 0o600); err != nil {
			t.Fatal(err)
		}
		if _, err := Load(path); err == nil || !strings.Contains(err.Error(), "origin") {
			t.Fatalf("origin %q accepted: %v", origin, err)
		}
	}
}
