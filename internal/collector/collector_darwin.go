//go:build darwin

package collector

import (
	"context"
	"os/exec"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
)

type platformCollector struct{ run darwinCommandRunner }

func Current() Collector { return platformCollector{run: runCommand} }
func runCommand(ctx context.Context, name string, args ...string) ([]byte, error) {
	return exec.CommandContext(ctx, name, args...).Output()
}

func (p platformCollector) Collect(ctx context.Context, _ config.Config, opt Options) ([]model.Certificate, []string, error) {
	return collectDarwin(ctx, opt, p.run)
}
