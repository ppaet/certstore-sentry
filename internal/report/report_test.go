package report

import (
	"bytes"
	"encoding/json"
	"testing"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestFormats(t *testing.T) {
	s := model.Scan{SchemaVersion: model.SchemaVersion, Certificates: []model.Certificate{{SHA256: "abc"}}, Findings: []model.Finding{{RuleID: "CSS001", Severity: "high", Fact: "expired", Fingerprint: "abc", Locations: []model.Location{{Platform: "linux", Scope: "machine", Store: "root"}}}}}
	for _, format := range []string{"table", "json", "sarif"} {
		var b bytes.Buffer
		if err := Write(&b, format, s); err != nil {
			t.Fatal(err)
		}
		if format != "table" {
			var x any
			if err := json.Unmarshal(b.Bytes(), &x); err != nil {
				t.Fatalf("%s invalid JSON: %v", format, err)
			}
		}
	}
}
