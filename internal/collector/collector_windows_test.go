//go:build windows

package collector

import (
	"context"
	"errors"
	"testing"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestWindowsCollectorContinuesAfterStoreError(t *testing.T) {
	p := platformCollector{enumerate: func(store, scope string, _ uint32, _ bool) ([]model.Certificate, error) {
		if store == "ROOT" && scope == "current_user" {
			return []model.Certificate{{SHA256: "a", Locations: []model.Location{{Platform: "windows", Store: store, Scope: scope}}}}, nil
		}
		return nil, errors.New("denied")
	}}
	certs, warnings, err := p.Collect(context.Background(), config.Default(), Options{})
	if err != nil {
		t.Fatal(err)
	}
	if len(certs) != 1 || len(warnings) != 17 {
		t.Fatalf("certs=%d warnings=%d", len(certs), len(warnings))
	}
}
