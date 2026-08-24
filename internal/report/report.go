package report

import (
	"encoding/json"
	"fmt"
	"io"
	"sort"
	"strings"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func Write(w io.Writer, format string, scan model.Scan) error {
	switch strings.ToLower(format) {
	case "json":
		e := json.NewEncoder(w)
		e.SetIndent("", "  ")
		return e.Encode(scan)
	case "table":
		return table(w, scan)
	case "sarif":
		return sarif(w, scan)
	default:
		return fmt.Errorf("unsupported format %q", format)
	}
}
func table(w io.Writer, s model.Scan) error {
	if _, err := fmt.Fprintf(w, "CERTIFICATES %d  FINDINGS %d  RISK %s/%d  WARNINGS %d\n", len(s.Certificates), len(s.Findings), strings.ToUpper(s.RiskLevel), s.RiskScore, len(s.Warnings)); err != nil {
		return err
	}
	fmt.Fprintln(w, "SEVERITY  RULE     FINGERPRINT       SUBJECT / FACT")
	for _, f := range s.Findings {
		subject := f.Fact
		if len(subject) > 70 {
			subject = subject[:67] + "..."
		}
		fmt.Fprintf(w, "%-9s %-8s %.16s  %s\n", strings.ToUpper(f.Severity), f.RuleID, f.Fingerprint, subject)
	}
	return nil
}

type sarifLog struct {
	Version string     `json:"version"`
	Schema  string     `json:"$schema"`
	Runs    []sarifRun `json:"runs"`
}
type sarifRun struct {
	Tool    sarifTool     `json:"tool"`
	Results []sarifResult `json:"results"`
}
type sarifTool struct {
	Driver sarifDriver `json:"driver"`
}
type sarifDriver struct {
	Name  string      `json:"name"`
	Rules []sarifRule `json:"rules"`
}
type sarifRule struct {
	ID               string            `json:"id"`
	Name             string            `json:"name"`
	ShortDescription map[string]string `json:"shortDescription"`
}
type sarifResult struct {
	RuleID    string            `json:"ruleId"`
	Level     string            `json:"level"`
	Message   map[string]string `json:"message"`
	Locations []sarifLocation   `json:"locations,omitempty"`
}
type sarifLocation struct {
	PhysicalLocation map[string]any `json:"physicalLocation"`
}

func sarif(w io.Writer, s model.Scan) error {
	rules := map[string]sarifRule{}
	var results []sarifResult
	for _, f := range s.Findings {
		rules[f.RuleID] = sarifRule{f.RuleID, f.Title, map[string]string{"text": f.Title}}
		level := "warning"
		if f.Severity == "info" || f.Severity == "low" {
			level = "note"
		} else if f.Severity == "high" || f.Severity == "critical" {
			level = "error"
		}
		r := sarifResult{RuleID: f.RuleID, Level: level, Message: map[string]string{"text": f.Fact + " Review: " + f.Review}}
		for _, l := range f.Locations {
			r.Locations = append(r.Locations, sarifLocation{map[string]any{"artifactLocation": map[string]string{"uri": "certstore://" + l.Platform + "/" + l.Scope + "/" + l.Store}, "region": map[string]int{"startLine": 1}}})
		}
		results = append(results, r)
	}
	var rs []sarifRule
	for _, r := range rules {
		rs = append(rs, r)
	}
	sort.Slice(rs, func(i, j int) bool { return rs[i].ID < rs[j].ID })
	log := sarifLog{"2.1.0", "https://json.schemastore.org/sarif-2.1.0.json", []sarifRun{{sarifTool{sarifDriver{"CertStoreSentry", rs}}, results}}}
	e := json.NewEncoder(w)
	e.SetIndent("", "  ")
	return e.Encode(log)
}
