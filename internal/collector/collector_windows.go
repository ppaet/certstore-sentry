//go:build windows

package collector

import (
	"context"
	"encoding/pem"
	"fmt"
	"runtime"
	"time"
	"unsafe"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
	"golang.org/x/sys/windows"
)

const (
	certStoreProvSystemW               = 10
	certSystemStoreCurrentUser  uint32 = 1 << 16
	certSystemStoreLocalMachine uint32 = 2 << 16
)

type windowsEnumerator func(string, string, uint32, bool) ([]model.Certificate, error)
type platformCollector struct{ enumerate windowsEnumerator }

func Current() Collector { return platformCollector{} }

func (p platformCollector) Collect(ctx context.Context, _ config.Config, opt Options) ([]model.Certificate, []string, error) {
	stores := []string{"MY", "ROOT", "CA", "TRUST", "AuthRoot", "TrustedPeople", "TrustedPublisher", "Disallowed", "AddressBook"}
	scopes := []struct {
		name string
		flag uint32
	}{{"current_user", certSystemStoreCurrentUser}, {"local_machine", certSystemStoreLocalMachine}}
	var out []model.Certificate
	var warnings []string
	enumerate := p.enumerate
	if enumerate == nil {
		enumerate = enumerateWindowsStore
	}
	for _, scope := range scopes {
		if !Match(scope.name, opt.Scope) {
			continue
		}
		for _, store := range stores {
			if !Match(store, opt.Store) {
				continue
			}
			if err := ctx.Err(); err != nil {
				return Merge(out), warnings, err
			}
			cs, err := enumerate(store, scope.name, scope.flag, opt.IncludePEM)
			if err != nil {
				warnings = append(warnings, fmt.Sprintf("%s/%s: %v", scope.name, store, err))
				continue
			}
			out = append(out, cs...)
		}
	}
	return Merge(out), warnings, nil
}

func enumerateWindowsStore(store, scope string, flag uint32, includePEM bool) ([]model.Certificate, error) {
	name, err := windows.UTF16PtrFromString(store)
	if err != nil {
		return nil, err
	}
	h, err := windows.CertOpenStore(certStoreProvSystemW, 0, 0, flag, uintptr(unsafe.Pointer(name)))
	if err != nil {
		return nil, err
	}
	defer windows.CertCloseStore(h, 0)
	var out []model.Certificate
	var prev *windows.CertContext
	for {
		cc, enumErr := windows.CertEnumCertificatesInStore(h, prev)
		if cc == nil {
			_ = enumErr
			break
		}
		prev = cc
		der := unsafe.Slice(cc.EncodedCert, cc.Length)
		copied := append([]byte(nil), der...)
		distrusted := store == "Disallowed"
		trust := "unknown"
		if distrusted {
			trust = "distrusted"
		}
		loc := model.Location{Platform: runtime.GOOS, Store: store, Scope: scope, SourceType: "windows_certificate_store", Source: scope + "/" + store, TrustStatus: trust, Distrusted: distrusted}
		if c, err := model.ParseDER(copied, loc, "windows-crypt32", time.Now()); err == nil {
			if includePEM {
				c.PEM = string(pem.EncodeToMemory(&pem.Block{Type: "CERTIFICATE", Bytes: copied}))
			}
			out = append(out, c)
		} else {
			out = append(out, model.ParseFailure(copied, loc, "windows-crypt32", time.Now(), err))
		}
	}
	return out, nil
}
