package collector

import (
	"bytes"
	"context"
	"fmt"
	"time"

	"github.com/ppaet/certstore-sentry/internal/model"
)

type darwinCommandRunner func(context.Context, string, ...string) ([]byte, error)

func collectDarwin(ctx context.Context, opt Options, run darwinCommandRunner) ([]model.Certificate, []string, error) {
	keychains := []struct{ name, scope, path string }{{"system-roots", "machine", "/System/Library/Keychains/SystemRootCertificates.keychain"}, {"system", "machine", "/Library/Keychains/System.keychain"}, {"login", "current_user", "login.keychain-db"}}
	var out []model.Certificate
	var warnings []string
	for _, k := range keychains {
		if !Match(k.name, opt.Store) || !Match(k.scope, opt.Scope) {
			continue
		}
		b, err := run(ctx, "security", "find-certificate", "-a", "-p", k.path)
		if err != nil {
			warnings = append(warnings, fmt.Sprintf("%s: %v", k.name, err))
			continue
		}
		loc := model.Location{Platform: "darwin", Store: k.name, Scope: k.scope, SourceType: "macos_keychain", Source: k.path, TrustStatus: "unknown"}
		cs, ws := model.ParsePEM(bytes.TrimSpace(b), loc, "macos-security", time.Now())
		if !opt.IncludePEM {
			for i := range cs {
				cs[i].PEM = ""
			}
		}
		out = append(out, cs...)
		warnings = append(warnings, ws...)
	}
	return Merge(out), warnings, nil
}
