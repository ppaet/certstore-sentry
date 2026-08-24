package collector

import (
	"context"
	"sort"
	"strings"

	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
)

type Options struct {
	Store, Scope string
	IncludePEM   bool
}

type Collector interface {
	Collect(context.Context, config.Config, Options) ([]model.Certificate, []string, error)
}

func Merge(certificates []model.Certificate) []model.Certificate {
	byID := make(map[string]model.Certificate)
	for _, c := range certificates {
		if old, ok := byID[c.SHA256]; ok {
			old.Locations = append(old.Locations, c.Locations...)
			old.Warnings = append(old.Warnings, c.Warnings...)
			byID[c.SHA256] = old
		} else {
			byID[c.SHA256] = c
		}
	}
	out := make([]model.Certificate, 0, len(byID))
	for _, c := range byID {
		sort.Slice(c.Locations, func(i, j int) bool { return locationKey(c.Locations[i]) < locationKey(c.Locations[j]) })
		out = append(out, c)
	}
	sort.Slice(out, func(i, j int) bool { return out[i].SHA256 < out[j].SHA256 })
	return out
}

func Match(value, filter string) bool { return filter == "" || strings.EqualFold(value, filter) }
func locationKey(l model.Location) string {
	return l.Platform + "\x00" + l.Scope + "\x00" + l.Store + "\x00" + l.Source
}
