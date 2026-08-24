package main

import (
	"bytes"
	"testing"

	"github.com/ppaet/certstore-sentry/internal/model"
)

func TestCommandExitCodes(t *testing.T) {
	var out, err bytes.Buffer
	if got := run([]string{"version"}, &out, &err); got != 0 {
		t.Fatal(got)
	}
	if got := run([]string{"unknown"}, &out, &err); got != 2 {
		t.Fatal(got)
	}
	if got := run([]string{"inspect", "bad"}, &out, &err); got != 2 {
		t.Fatal(got)
	}
}
func TestFailOn(t *testing.T) {
	fs := []model.Finding{{Severity: "medium"}}
	if !reached(fs, "low") || !reached(fs, "medium") || reached(fs, "high") || reached(fs, "") {
		t.Fatal("unexpected threshold behavior")
	}
}
