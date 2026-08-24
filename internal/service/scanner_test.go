package service

import (
	"strings"
	"testing"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestRedact(t *testing.T) {
	certs := []model.Certificate{{Locations: []model.Location{{Source: "/secret/path/cert.pem"}, {Source: "current_user/ROOT"}}}}
	warnings := []string{"failed /secret/path"}
	redact(certs, warnings, []string{"/secret/path"})
	if !strings.HasPrefix(certs[0].Locations[0].Source, "[redacted]/") || certs[0].Locations[1].Source != "current_user/ROOT" || strings.Contains(warnings[0], "/secret/path") {
		t.Fatalf("certs=%#v warnings=%v", certs, warnings)
	}
}
