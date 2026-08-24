package service

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"path/filepath"
	"runtime"
	"strings"
	"time"

	"github.com/ppaet/certstore-sentry/internal/analyzer"
	"github.com/ppaet/certstore-sentry/internal/collector"
	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
)

type Scanner interface {
	Scan(context.Context, collector.Options) (model.Scan, error)
}
type RuntimeScanner struct {
	Config    config.Config
	Collector collector.Collector
}

func (s RuntimeScanner) Scan(ctx context.Context, opt collector.Options) (model.Scan, error) {
	start := time.Now().UTC()
	cs, warnings, err := s.Collector.Collect(ctx, s.Config, opt)
	if s.Config.Scan.RedactPaths {
		redact(cs, warnings, s.Config.Scan.Paths)
	}
	scan := model.Scan{SchemaVersion: model.SchemaVersion, ID: newID(), StartedAt: start, CompletedAt: time.Now().UTC(), Platform: runtime.GOOS, Certificates: cs, Warnings: warnings}
	scan.Findings = analyzer.Analyze(cs, analyzer.Config{ExpiringDays: s.Config.Analysis.ExpiringDays, MaxValidityDays: s.Config.Analysis.MaxValidityDays})
	scan.RiskScore, scan.RiskLevel = analyzer.Score(scan.Findings, s.Config.Analysis.SeverityWeights)
	return scan, err
}
func redact(certs []model.Certificate, warnings []string, configured []string) {
	for i := range certs {
		for j := range certs[i].Locations {
			source := certs[i].Locations[j].Source
			if source != "" && !strings.HasPrefix(source, "current_user/") && !strings.HasPrefix(source, "local_machine/") {
				certs[i].Locations[j].Source = "[redacted]/" + filepath.Base(source)
			}
		}
	}
	for i := range warnings {
		for _, path := range configured {
			if path != "" {
				warnings[i] = strings.ReplaceAll(warnings[i], path, "[redacted]")
			}
		}
	}
}
func newID() string {
	var b [12]byte
	if _, err := rand.Read(b[:]); err != nil {
		return time.Now().UTC().Format("20060102T150405.000000000")
	}
	return hex.EncodeToString(b[:])
}
