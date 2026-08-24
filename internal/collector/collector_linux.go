//go:build linux

package collector

import (
	"context"
	"crypto/x509"
	"encoding/pem"
	"errors"
	"fmt"
	"io/fs"
	"os"
	"os/exec"
	"path/filepath"
	"runtime"
	"strings"
	"time"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
)

type platformCollector struct{}

func Current() Collector { return platformCollector{} }

type linuxRoot struct{ path, store, sourceType string }

func (platformCollector) Collect(ctx context.Context, cfg config.Config, opt Options) ([]model.Certificate, []string, error) {
	roots := []linuxRoot{
		{"/etc/ssl/certs/ca-certificates.crt", "system-ca-bundle", "bundle_member"},
		{"/etc/pki/tls/certs/ca-bundle.crt", "system-ca-bundle", "bundle_member"},
		{"/etc/ca-certificates/extracted/tls-ca-bundle.pem", "system-ca-bundle", "bundle_member"},
		{"/etc/ssl/certs", "system-ca-directory", "trust_anchor_directory"},
		{"/usr/local/share/ca-certificates", "local-ca-directory", "trust_anchor_directory"},
		{"/etc/pki/ca-trust/source/anchors", "local-ca-directory", "trust_anchor_directory"},
	}
	for _, p := range cfg.Scan.Paths {
		roots = append(roots, linuxRoot{p, "custom", "certificate_file"})
	}
	var all []model.Certificate
	var warnings []string
	if Match("p11-kit", opt.Store) && Match("machine", opt.Scope) {
		cs, ws := collectP11Kit(ctx, opt.IncludePEM)
		all = append(all, cs...)
		warnings = append(warnings, ws...)
	}
	seenFiles := map[string]bool{}
	count := 0
	for _, root := range roots {
		if !Match(root.store, opt.Store) || !Match("machine", opt.Scope) {
			continue
		}
		info, err := os.Lstat(root.path)
		if errors.Is(err, os.ErrNotExist) {
			continue
		}
		if err != nil {
			warnings = append(warnings, fmt.Sprintf("%s: %v", root.path, err))
			continue
		}
		if info.Mode().IsRegular() {
			cs, ws := readLinuxFile(ctx, root, cfg, seenFiles, opt.IncludePEM)
			all = append(all, cs...)
			warnings = append(warnings, ws...)
			continue
		}
		baseDepth := strings.Count(filepath.Clean(root.path), string(os.PathSeparator))
		err = filepath.WalkDir(root.path, func(path string, d fs.DirEntry, walkErr error) error {
			if walkErr != nil {
				warnings = append(warnings, fmt.Sprintf("%s: %v", path, walkErr))
				return nil
			}
			if err := ctx.Err(); err != nil {
				return err
			}
			depth := strings.Count(filepath.Clean(path), string(os.PathSeparator)) - baseDepth
			if d.IsDir() && depth > cfg.Scan.MaxDepth {
				return filepath.SkipDir
			}
			if d.IsDir() {
				return nil
			}
			if count >= cfg.Scan.MaxFiles {
				return fmt.Errorf("file limit %d reached", cfg.Scan.MaxFiles)
			}
			count++
			lr := root
			lr.path = path
			cs, ws := readLinuxFile(ctx, lr, cfg, seenFiles, opt.IncludePEM)
			all = append(all, cs...)
			warnings = append(warnings, ws...)
			return nil
		})
		if err != nil {
			if ctx.Err() != nil {
				return Merge(all), warnings, ctx.Err()
			}
			warnings = append(warnings, fmt.Sprintf("%s: %v", root.path, err))
		}
	}
	return Merge(all), warnings, nil
}

func collectP11Kit(ctx context.Context, includePEM bool) ([]model.Certificate, []string) {
	if _, err := exec.LookPath("trust"); err != nil {
		return nil, nil
	}
	f, err := os.CreateTemp("", "certstore-sentry-p11-*.pem")
	if err != nil {
		return nil, []string{"p11-kit temporary output: " + err.Error()}
	}
	name := f.Name()
	_ = f.Close()
	defer os.Remove(name)
	cmd := exec.CommandContext(ctx, "trust", "extract", "--filter=ca-anchors", "--format=pem-bundle", "--overwrite", name)
	if out, err := cmd.CombinedOutput(); err != nil {
		return nil, []string{fmt.Sprintf("p11-kit trust extract: %v (%s)", err, strings.TrimSpace(string(out)))}
	}
	b, err := os.ReadFile(name)
	if err != nil {
		return nil, []string{"p11-kit output: " + err.Error()}
	}
	loc := model.Location{Platform: runtime.GOOS, Store: "p11-kit", Scope: "machine", SourceType: "native_trust_anchor", Source: "p11-kit", TrustStatus: "trusted"}
	cs, warnings := model.ParsePEM(b, loc, "linux-p11-kit", time.Now())
	if !includePEM {
		for i := range cs {
			cs[i].PEM = ""
		}
	}
	return cs, warnings
}

func readLinuxFile(ctx context.Context, root linuxRoot, cfg config.Config, seen map[string]bool, includePEM bool) ([]model.Certificate, []string) {
	if ctx.Err() != nil {
		return nil, nil
	}
	clean, err := filepath.EvalSymlinks(root.path)
	if err != nil {
		return nil, []string{fmt.Sprintf("%s: %v", root.path, err)}
	}
	clean, err = filepath.Abs(clean)
	if err != nil || seen[clean] {
		return nil, nil
	}
	seen[clean] = true
	info, err := os.Stat(clean)
	if err != nil || !info.Mode().IsRegular() {
		return nil, nil
	}
	if info.Size() <= 0 || info.Size() > cfg.Scan.MaxFileBytes {
		if info.Size() > cfg.Scan.MaxFileBytes {
			return nil, []string{fmt.Sprintf("skipped oversized certificate file %s", root.path)}
		}
		return nil, nil
	}
	b, err := os.ReadFile(clean)
	if err != nil {
		return nil, []string{fmt.Sprintf("%s: %v", root.path, err)}
	}
	loc := model.Location{Platform: runtime.GOOS, Store: root.store, Scope: "machine", SourceType: root.sourceType, Source: root.path, TrustStatus: "unknown"}
	if bytesContainPEM(b) {
		cs, warnings := model.ParsePEM(b, loc, "linux-files", time.Now())
		if !includePEM {
			for i := range cs {
				cs[i].PEM = ""
			}
		}
		return cs, warnings
	}
	if c, err := model.ParseDER(b, loc, "linux-files", time.Now()); err == nil {
		if includePEM {
			c.PEM = string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: b}))
		}
		return []model.Certificate{c}, nil
	} else if isCertificateExtension(root.path) {
		return []model.Certificate{model.ParseFailure(b, loc, "linux-files", time.Now(), err)}, []string{fmt.Sprintf("%s: %v", root.path, err)}
	}
	if certs, err := x509.ParseCertificates(b); err == nil {
		var out []model.Certificate
		for _, x := range certs {
			c, e := model.ParseDER(x.Raw, loc, "linux-files", time.Now())
			if e == nil {
				if includePEM {
					c.PEM = string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: x.Raw}))
				}
				out = append(out, c)
			}
		}
		return out, nil
	}
	return nil, nil
}

func isCertificateExtension(path string) bool {
	switch strings.ToLower(filepath.Ext(path)) {
	case ".pem", ".crt", ".cer", ".der":
		return true
	}
	return false
}

func bytesContainPEM(b []byte) bool { block, _ := pem.Decode(b); return block != nil }
