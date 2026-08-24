package main

import (
	"context"
	"encoding/json"
	"errors"
	"flag"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/ppaet/certstore-sentry/internal/api"
	"github.com/ppaet/certstore-sentry/internal/baseline"
	"github.com/ppaet/certstore-sentry/internal/collector"
	"github.com/ppaet/certstore-sentry/internal/config"
	"github.com/ppaet/certstore-sentry/internal/model"
	"github.com/ppaet/certstore-sentry/internal/report"
	"github.com/ppaet/certstore-sentry/internal/service"
	"github.com/ppaet/certstore-sentry/internal/storage"
)

var version = "dev"

func main() { os.Exit(run(os.Args[1:], os.Stdout, os.Stderr)) }
func run(args []string, stdout, stderr io.Writer) int {
	if len(args) == 0 {
		usage(stderr)
		return 2
	}
	switch args[0] {
	case "scan":
		return scanCommand(args[1:], stdout, stderr)
	case "inspect":
		return inspectCommand(args[1:], stdout, stderr)
	case "baseline":
		return baselineCommand(args[1:], stdout, stderr)
	case "serve":
		return serveCommand(args[1:], stdout, stderr)
	case "version":
		fmt.Fprintf(stdout, "certstore-sentry %s\n", version)
		return 0
	case "help", "-h", "--help":
		usage(stdout)
		return 0
	default:
		fmt.Fprintf(stderr, "unknown command %q\n", args[0])
		usage(stderr)
		return 2
	}
}
func usage(w io.Writer) {
	fmt.Fprintln(w, "Usage: certstore-sentry <scan|inspect|baseline|serve|version> [options]")
}

type commonScanFlags struct {
	config, store, scope string
	timeout              time.Duration
	includePEM           bool
}

func addCommon(fs *flag.FlagSet, c *commonScanFlags) {
	fs.StringVar(&c.config, "config", "", "YAML configuration file")
	fs.StringVar(&c.store, "store", "", "limit store name")
	fs.StringVar(&c.scope, "scope", "", "limit scope name")
	fs.DurationVar(&c.timeout, "timeout", 0, "scan timeout")
}
func makeScanner(path string) (config.Config, service.RuntimeScanner, error) {
	cfg, err := config.Load(path)
	if err != nil {
		return cfg, service.RuntimeScanner{}, err
	}
	return cfg, service.RuntimeScanner{Config: cfg, Collector: collector.Current()}, nil
}
func performScan(c commonScanFlags) (model.Scan, error) {
	cfg, s, err := makeScanner(c.config)
	if err != nil {
		return model.Scan{}, err
	}
	timeout := cfg.Scan.Timeout
	if c.timeout > 0 {
		timeout = c.timeout
	}
	ctx, cancel := context.WithTimeout(context.Background(), timeout)
	defer cancel()
	return s.Scan(ctx, collector.Options{Store: c.store, Scope: c.scope, IncludePEM: c.includePEM})
}
func scanCommand(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("scan", flag.ContinueOnError)
	fs.SetOutput(stderr)
	var c commonScanFlags
	addCommon(fs, &c)
	format := fs.String("format", "table", "table, json, or sarif")
	output := fs.String("output", "", "output path")
	includePEM := fs.Bool("include-pem", false, "include public certificate PEM (not private keys)")
	failOn := fs.String("fail-on", "", "exit 1 at or above severity")
	_ = fs.Bool("no-color", false, "disable color output")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	if *failOn != "" && !validSeverity(*failOn) {
		fmt.Fprintln(stderr, "invalid --fail-on severity")
		return 2
	}
	c.includePEM = *includePEM
	scan, err := performScan(c)
	if err != nil {
		fmt.Fprintln(stderr, "scan failed:", err)
		return 3
	}
	if !*includePEM {
		for i := range scan.Certificates {
			scan.Certificates[i].PEM = ""
		}
	}
	w := stdout
	var f *os.File
	if *output != "" {
		f, err = os.OpenFile(*output, os.O_CREATE|os.O_TRUNC|os.O_WRONLY, 0600)
		if err != nil {
			fmt.Fprintln(stderr, "open output:", err)
			return 3
		}
		defer f.Close()
		w = f
	}
	if err = report.Write(w, *format, scan); err != nil {
		fmt.Fprintln(stderr, "write report:", err)
		return 2
	}
	for _, warning := range scan.Warnings {
		fmt.Fprintln(stderr, "warning:", warning)
	}
	if reached(scan.Findings, *failOn) {
		return 1
	}
	return 0
}
func reached(fs []model.Finding, threshold string) bool {
	rank := map[string]int{"info": 0, "low": 1, "medium": 2, "high": 3, "critical": 4, "needs_review": 2}
	t, ok := rank[strings.ToLower(threshold)]
	if threshold == "" {
		return false
	}
	if !ok {
		return false
	}
	for _, f := range fs {
		if rank[f.Severity] >= t {
			return true
		}
	}
	return false
}
func validSeverity(s string) bool {
	switch strings.ToLower(s) {
	case "info", "low", "medium", "high", "critical", "needs_review":
		return true
	}
	return false
}
func inspectCommand(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("inspect", flag.ContinueOnError)
	fs.SetOutput(stderr)
	var c commonScanFlags
	addCommon(fs, &c)
	if err := fs.Parse(args); err != nil {
		return 2
	}
	if fs.NArg() != 1 || !model.IsValidFingerprint(fs.Arg(0)) {
		fmt.Fprintln(stderr, "inspect requires one SHA-256 fingerprint")
		return 2
	}
	scan, err := performScan(c)
	if err != nil {
		fmt.Fprintln(stderr, "scan failed:", err)
		return 3
	}
	id := model.NormalizeFingerprint(fs.Arg(0))
	for _, cert := range scan.Certificates {
		if cert.SHA256 == id {
			cert.PEM = ""
			enc := json.NewEncoder(stdout)
			enc.SetIndent("", "  ")
			_ = enc.Encode(cert)
			return 0
		}
	}
	fmt.Fprintln(stderr, "certificate not found")
	return 3
}
func baselineCommand(args []string, stdout, stderr io.Writer) int {
	if len(args) == 0 {
		fmt.Fprintln(stderr, "baseline requires create, diff, or verify")
		return 2
	}
	switch args[0] {
	case "create":
		return baselineCreate(args[1:], stdout, stderr)
	case "diff":
		return baselineDiff(args[1:], stdout, stderr)
	case "verify":
		return baselineVerify(args[1:], stdout, stderr)
	default:
		fmt.Fprintln(stderr, "unknown baseline command")
		return 2
	}
}
func baselineCreate(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("baseline create", flag.ContinueOnError)
	fs.SetOutput(stderr)
	var c commonScanFlags
	addCommon(fs, &c)
	output := fs.String("output", "baseline.json", "baseline path")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	scan, err := performScan(c)
	if err != nil {
		fmt.Fprintln(stderr, "scan failed:", err)
		return 3
	}
	b := baseline.Create(scan.Certificates, version, time.Now())
	if err = baseline.Write(*output, b); err != nil {
		fmt.Fprintln(stderr, "write baseline:", err)
		return 3
	}
	fmt.Fprintf(stdout, "created %s with %d certificates, digest %s\n", *output, len(b.Entries), b.Digest)
	return 0
}
func baselineDiff(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("baseline diff", flag.ContinueOnError)
	fs.SetOutput(stderr)
	var c commonScanFlags
	addCommon(fs, &c)
	path := fs.String("baseline", "baseline.json", "baseline path")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	b, err := baseline.Read(*path)
	if err != nil {
		fmt.Fprintln(stderr, "read baseline:", err)
		return 4
	}
	scan, err := performScan(c)
	if err != nil {
		fmt.Fprintln(stderr, "scan failed:", err)
		return 3
	}
	changes := baseline.Diff(b, scan.Certificates)
	enc := json.NewEncoder(stdout)
	enc.SetIndent("", "  ")
	_ = enc.Encode(map[string]any{"schema_version": model.SchemaVersion, "changes": changes})
	if len(changes) > 0 {
		return 1
	}
	return 0
}
func baselineVerify(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("baseline verify", flag.ContinueOnError)
	fs.SetOutput(stderr)
	path := fs.String("baseline", "baseline.json", "baseline path")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	b, err := baseline.Read(*path)
	if err != nil {
		fmt.Fprintln(stderr, "baseline verification failed:", err)
		return 4
	}
	fmt.Fprintf(stdout, "baseline verified: %d certificates, digest %s\n", len(b.Entries), b.Digest)
	return 0
}
func serveCommand(args []string, stdout, stderr io.Writer) int {
	fs := flag.NewFlagSet("serve", flag.ContinueOnError)
	fs.SetOutput(stderr)
	configPath := fs.String("config", "", "YAML configuration file")
	listen := fs.String("listen", "", "loopback listen address")
	database := fs.String("database", "", "SQLite database path")
	if err := fs.Parse(args); err != nil {
		return 2
	}
	cfg, scanner, err := makeScanner(*configPath)
	if err != nil {
		fmt.Fprintln(stderr, "config:", err)
		return 2
	}
	if *listen != "" {
		cfg.API.Listen = *listen
	}
	if *database != "" {
		cfg.API.Database = *database
	}
	token := os.Getenv(cfg.API.TokenEnv)
	if err = api.ValidateAccess(cfg.API.Listen, cfg.API.RemoteEnabled, token); err != nil {
		fmt.Fprintln(stderr, err)
		return 2
	}
	store, err := storage.Open(cfg.API.Database)
	if err != nil {
		fmt.Fprintln(stderr, "open database:", err)
		return 3
	}
	defer store.Close()
	handler := api.NewWithOptions(store, scanner, cfg.API.MaxConcurrentScans, version, api.Options{
		Token:          token,
		AllowedOrigins: cfg.API.AllowedOrigins,
	}).Handler()
	server := api.Server(cfg.API.Listen, handler)
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	go func() {
		<-ctx.Done()
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		_ = api.Shutdown(shutdownCtx, server)
	}()
	logger := slog.New(slog.NewJSONHandler(stderr, nil))
	logger.Info("server starting", "listen", cfg.API.Listen, "database", cfg.API.Database)
	fmt.Fprintf(stdout, "listening on http://%s\n", cfg.API.Listen)
	err = server.ListenAndServe()
	if err != nil && !errors.Is(err, http.ErrServerClosed) {
		logger.Error("server failed", "error", err)
		return 3
	}
	return 0
}
