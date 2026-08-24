package collector

import (
	"context"
	"encoding/pem"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/testutil"
)

func TestDarwinCollectorParsesSimulatedSecurityOutput(t *testing.T) {
	der := testutil.DERCertificate(t, "mac", true, time.Now().Add(-time.Hour), time.Now().Add(time.Hour), 2048)
	one := pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: der})
	output := append(append([]byte{}, one...), one...)
	certs, warnings, err := collectDarwin(context.Background(), Options{}, func(context.Context, string, ...string) ([]byte, error) { return output, nil })
	if err != nil {
		t.Fatal(err)
	}
	if len(warnings) != 0 || len(certs) != 1 {
		t.Fatalf("certs=%d warnings=%v", len(certs), warnings)
	}
	if len(certs[0].Locations) != 6 {
		t.Fatalf("locations=%d", len(certs[0].Locations))
	}
}
