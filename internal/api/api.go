package api

import (
	"context"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/ppaet/certstore-sentry/internal/baseline"
	"github.com/ppaet/certstore-sentry/internal/collector"
	"github.com/ppaet/certstore-sentry/internal/model"
	"github.com/ppaet/certstore-sentry/internal/service"
	"github.com/ppaet/certstore-sentry/internal/storage"
)

const maxBodyBytes = 1 << 20

type API struct {
	store   *storage.Store
	scanner service.Scanner
	sem     chan struct{}
	version string
	options Options
	jobsMu  sync.RWMutex
	jobs    map[string]ScanJob
}

type Options struct {
	Token          string
	AllowedOrigins []string
}

type ScanJob struct {
	ID          string     `json:"id"`
	Status      string     `json:"status"`
	ScanID      string     `json:"scan_id,omitempty"`
	Error       string     `json:"error,omitempty"`
	StartedAt   time.Time  `json:"started_at"`
	CompletedAt *time.Time `json:"completed_at,omitempty"`
}

func New(store *storage.Store, scanner service.Scanner, maxConcurrent int, version string) *API {
	return NewWithOptions(store, scanner, maxConcurrent, version, Options{})
}
func NewWithOptions(store *storage.Store, scanner service.Scanner, maxConcurrent int, version string, options Options) *API {
	if maxConcurrent < 1 {
		maxConcurrent = 1
	}
	return &API{store: store, scanner: scanner, sem: make(chan struct{}, maxConcurrent), version: version, options: options, jobs: make(map[string]ScanJob)}
}
func (a *API) Handler() http.Handler {
	return securityHeaders(a.cors(a.authenticate(http.HandlerFunc(a.route))))
}
func securityHeaders(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("X-Content-Type-Options", "nosniff")
		w.Header().Set("Cache-Control", "no-store")
		w.Header().Set("Content-Security-Policy", "default-src 'none'; frame-ancestors 'none'")
		next.ServeHTTP(w, r)
	})
}
func (a *API) route(w http.ResponseWriter, r *http.Request) {
	p := strings.Trim(r.URL.Path, "/")
	switch {
	case r.Method == "GET" && p == "healthz":
		writeJSON(w, 200, map[string]string{"status": "ok"})
	case r.Method == "GET" && p == "readyz":
		writeJSON(w, 200, map[string]string{"status": "ready"})
	case r.Method == "GET" && p == "api/v1/version":
		writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "api_schema_version": model.SchemaVersion, "version": a.version})
	case r.Method == "GET" && p == "api/v1/dashboard":
		a.dashboard(w, r)
	case r.Method == "GET" && p == "api/v1/certificates":
		a.certificates(w, r)
	case r.Method == "GET" && p == "api/v1/findings":
		a.findings(w, r)
	case r.Method == "GET" && p == "api/v1/diff":
		a.scanDiff(w, r)
	case strings.HasPrefix(p, "api/v1/scan-jobs/"):
		a.scanJob(w, r, strings.TrimPrefix(p, "api/v1/scan-jobs/"))
	case p == "api/v1/scans":
		a.scans(w, r)
	case strings.HasPrefix(p, "api/v1/scans/"):
		a.scanResource(w, r, strings.TrimPrefix(p, "api/v1/scans/"))
	case strings.HasPrefix(p, "api/v1/certificates/"):
		a.certificate(w, r, strings.TrimPrefix(p, "api/v1/certificates/"))
	case p == "api/v1/baselines":
		a.baselines(w, r)
	case strings.HasPrefix(p, "api/v1/baselines/"):
		a.baselineResource(w, r, strings.TrimPrefix(p, "api/v1/baselines/"))
	default:
		writeError(w, 404, "not_found", "resource not found")
	}
}
func (a *API) scans(w http.ResponseWriter, r *http.Request) {
	if r.Method == "GET" {
		a.listScans(w, r)
		return
	}
	if r.Method != "POST" {
		method(w)
		return
	}
	var req struct {
		Store string `json:"store"`
		Scope string `json:"scope"`
	}
	if !decodeBody(w, r, &req) {
		return
	}
	select {
	case a.sem <- struct{}{}:
	default:
		status := http.StatusTooManyRequests
		if strings.Contains(strings.ToLower(r.Header.Get("Prefer")), "respond-async") {
			status = http.StatusConflict
		}
		writeError(w, status, "scan_in_progress", "another scan is already running")
		return
	}
	if strings.Contains(strings.ToLower(r.Header.Get("Prefer")), "respond-async") {
		a.startAsyncScan(w, req.Store, req.Scope)
		return
	}
	defer func() { <-a.sem }()
	scan, err := a.scanner.Scan(r.Context(), collector.Options{Store: req.Store, Scope: req.Scope})
	if err != nil {
		writeError(w, 500, "scan_failed", err.Error())
		return
	}
	if err = a.store.SaveScan(r.Context(), scan); err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	writeJSON(w, 201, scan)
}
func (a *API) scanResource(w http.ResponseWriter, r *http.Request, rest string) {
	if r.Method != "GET" {
		method(w)
		return
	}
	parts := strings.Split(rest, "/")
	if len(parts) > 2 || parts[0] == "" {
		writeError(w, 404, "not_found", "resource not found")
		return
	}
	scan, err := a.store.GetScan(r.Context(), parts[0])
	if storage.IsNotFound(err) {
		writeError(w, 404, "not_found", "scan not found")
		return
	}
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	if len(parts) == 1 {
		writeJSON(w, 200, scan)
		return
	}
	switch parts[1] {
	case "certificates":
		writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "certificates": scan.Certificates})
	case "findings":
		writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "findings": scan.Findings})
	default:
		writeError(w, 404, "not_found", "resource not found")
	}
}
func (a *API) certificate(w http.ResponseWriter, r *http.Request, fp string) {
	if r.Method != "GET" {
		method(w)
		return
	}
	if !model.IsValidFingerprint(fp) {
		writeError(w, 400, "invalid_fingerprint", "fingerprint must be 64 hexadecimal characters")
		return
	}
	c, err := a.store.GetCertificate(r.Context(), model.NormalizeFingerprint(fp))
	if storage.IsNotFound(err) {
		writeError(w, 404, "not_found", "certificate not found")
		return
	}
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	c.PEM = ""
	observation, err := a.store.GetCertificateObservation(r.Context(), c.SHA256)
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	baselineStatus, baselineID := "not_evaluated", ""
	baselineSummaries, err := a.store.ListBaselines(r.Context())
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	if len(baselineSummaries) > 0 {
		baselineID = baselineSummaries[0].ID
		baselineStatus = "not_in_latest_baseline"
		latest, baselineErr := a.store.GetBaseline(r.Context(), baselineID)
		if baselineErr != nil {
			writeError(w, 500, "storage_error", baselineErr.Error())
			return
		}
		for _, entry := range latest.Entries {
			if entry.Fingerprint == c.SHA256 {
				baselineStatus = "approved"
				break
			}
		}
	}
	raw, _ := json.Marshal(c)
	response := make(map[string]any)
	_ = json.Unmarshal(raw, &response)
	response["schema_version"] = model.SchemaVersion
	response["first_seen"] = observation.FirstSeen
	response["last_seen"] = observation.LastSeen
	response["baseline_status"] = baselineStatus
	if baselineID != "" {
		response["baseline_id"] = baselineID
	}
	writeJSON(w, 200, response)
}
func (a *API) baselines(w http.ResponseWriter, r *http.Request) {
	if r.Method == "GET" {
		x, err := a.store.ListBaselines(r.Context())
		if err != nil {
			writeError(w, 500, "storage_error", err.Error())
			return
		}
		writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "baselines": x})
		return
	}
	if r.Method != "POST" {
		method(w)
		return
	}
	var req struct {
		ScanID string `json:"scan_id"`
		ID     string `json:"id"`
	}
	if !decodeBody(w, r, &req) {
		return
	}
	scan, err := a.store.GetScan(r.Context(), req.ScanID)
	if storage.IsNotFound(err) {
		writeError(w, 404, "not_found", "scan not found")
		return
	}
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	if req.ID == "" {
		req.ID = scan.ID
	}
	b := baseline.Create(scan.Certificates, a.version, time.Now())
	if err = a.store.SaveBaseline(r.Context(), req.ID, b); err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	writeJSON(w, 201, map[string]any{"id": req.ID, "baseline": b})
}
func (a *API) baselineResource(w http.ResponseWriter, r *http.Request, rest string) {
	parts := strings.Split(rest, "/")
	if len(parts) == 1 && r.Method == "GET" {
		b, err := a.store.GetBaseline(r.Context(), parts[0])
		if storage.IsNotFound(err) {
			writeError(w, 404, "not_found", "baseline not found")
			return
		}
		if err != nil {
			writeError(w, 500, "storage_error", err.Error())
			return
		}
		writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "id": parts[0], "baseline": b, "verified": true})
		return
	}
	if r.Method != "POST" {
		method(w)
		return
	}
	if len(parts) != 2 || parts[1] != "diff" {
		writeError(w, 404, "not_found", "resource not found")
		return
	}
	var req struct {
		ScanID string `json:"scan_id"`
	}
	if !decodeBody(w, r, &req) {
		return
	}
	b, err := a.store.GetBaseline(r.Context(), parts[0])
	if storage.IsNotFound(err) {
		writeError(w, 404, "not_found", "baseline not found")
		return
	}
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	scan, err := a.store.GetScan(r.Context(), req.ScanID)
	if storage.IsNotFound(err) {
		writeError(w, 404, "not_found", "scan not found")
		return
	}
	if err != nil {
		writeError(w, 500, "storage_error", err.Error())
		return
	}
	writeJSON(w, 200, map[string]any{"schema_version": model.SchemaVersion, "changes": baseline.Diff(b, scan.Certificates)})
}
func decodeBody(w http.ResponseWriter, r *http.Request, dst any) bool {
	r.Body = http.MaxBytesReader(w, r.Body, maxBodyBytes)
	dec := json.NewDecoder(r.Body)
	dec.DisallowUnknownFields()
	if err := dec.Decode(dst); err != nil {
		status := 400
		if strings.Contains(err.Error(), "request body too large") {
			status = 413
		}
		writeError(w, status, "invalid_request", err.Error())
		return false
	}
	return true
}
func method(w http.ResponseWriter) { writeError(w, 405, "method_not_allowed", "method not allowed") }
func writeError(w http.ResponseWriter, status int, code, msg string) {
	writeJSON(w, status, map[string]any{"schema_version": model.SchemaVersion, "error": map[string]string{"code": code, "message": msg}})
}
func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("X-CertStoreSentry-Schema-Version", model.SchemaVersion)
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}
func ValidateListen(address string) error {
	host, _, err := net.SplitHostPort(address)
	if err != nil {
		return fmt.Errorf("invalid listen address: %w", err)
	}
	ip := net.ParseIP(host)
	if !strings.EqualFold(host, "localhost") && (ip == nil || !ip.IsLoopback()) {
		return fmt.Errorf("unauthenticated API must bind to an IP loopback address")
	}
	return nil
}
func ValidateAccess(address string, remoteEnabled bool, token string) error {
	host, _, err := net.SplitHostPort(address)
	if err != nil {
		return fmt.Errorf("invalid listen address: %w", err)
	}
	ip := net.ParseIP(host)
	if strings.EqualFold(host, "localhost") || ip != nil && ip.IsLoopback() {
		return nil
	}
	if !remoteEnabled {
		return fmt.Errorf("non-loopback API listening requires api.remote_enabled")
	}
	if token == "" {
		return fmt.Errorf("non-loopback API listening requires authentication token")
	}
	return nil
}

func (a *API) authenticate(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if a.options.Token == "" || !strings.HasPrefix(strings.Trim(r.URL.Path, "/"), "api/") || r.Method == http.MethodOptions {
			next.ServeHTTP(w, r)
			return
		}
		provided := strings.TrimPrefix(r.Header.Get("Authorization"), "Bearer ")
		providedHash := sha256.Sum256([]byte(provided))
		expectedHash := sha256.Sum256([]byte(a.options.Token))
		if subtle.ConstantTimeCompare(providedHash[:], expectedHash[:]) != 1 {
			writeError(w, http.StatusUnauthorized, "unauthorized", "valid bearer token required")
			return
		}
		next.ServeHTTP(w, r)
	})
}

func (a *API) cors(next http.Handler) http.Handler {
	allowed := make(map[string]struct{}, len(a.options.AllowedOrigins))
	for _, origin := range a.options.AllowedOrigins {
		allowed[origin] = struct{}{}
	}
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		origin := r.Header.Get("Origin")
		if origin == "" {
			next.ServeHTTP(w, r)
			return
		}
		if _, ok := allowed[origin]; !ok {
			writeError(w, http.StatusForbidden, "origin_not_allowed", "request origin is not allowed")
			return
		}
		w.Header().Set("Access-Control-Allow-Origin", origin)
		w.Header().Set("Vary", "Origin")
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type, Prefer")
		w.Header().Set("Access-Control-Max-Age", "600")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}
func Server(address string, h http.Handler) *http.Server {
	return &http.Server{Addr: address, Handler: h, ReadHeaderTimeout: 5 * time.Second, ReadTimeout: 15 * time.Second, WriteTimeout: 5 * time.Minute, IdleTimeout: 60 * time.Second, MaxHeaderBytes: 32 << 10}
}
func Shutdown(ctx context.Context, s *http.Server) error { return s.Shutdown(ctx) }
