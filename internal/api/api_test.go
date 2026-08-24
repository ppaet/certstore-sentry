package api

import (
	"context"
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/ppaet/certstore-sentry/internal/collector"
	"github.com/ppaet/certstore-sentry/internal/model"
	"github.com/ppaet/certstore-sentry/internal/storage"
)

type fakeScanner struct{}

func (fakeScanner) Scan(context.Context, collector.Options) (model.Scan, error) {
	now := time.Now()
	return model.Scan{SchemaVersion: model.SchemaVersion, ID: "scan1", StartedAt: now, CompletedAt: now, Platform: "test", RiskScore: 60, RiskLevel: "high", Certificates: []model.Certificate{{SHA256: strings.Repeat("a", 64), Subject: "CN=test"}}}, nil
}

type blockingScanner struct {
	started chan struct{}
	release chan struct{}
}

func (b blockingScanner) Scan(ctx context.Context, _ collector.Options) (model.Scan, error) {
	select {
	case b.started <- struct{}{}:
	case <-ctx.Done():
		return model.Scan{}, ctx.Err()
	}
	select {
	case <-b.release:
	case <-ctx.Done():
		return model.Scan{}, ctx.Err()
	}
	now := time.Now()
	return model.Scan{SchemaVersion: model.SchemaVersion, ID: "blocking", StartedAt: now, CompletedAt: now, Platform: "test"}, nil
}
func setup(t *testing.T) (http.Handler, *storage.Store) {
	t.Helper()
	s, err := storage.Open(filepath.Join(t.TempDir(), "test.db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { s.Close() })
	return New(s, fakeScanner{}, 1, "test").Handler(), s
}
func request(t *testing.T, h http.Handler, method, path, body string) *httptest.ResponseRecorder {
	t.Helper()
	r := httptest.NewRequest(method, path, strings.NewReader(body))
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	return w
}
func TestHealthScanAndQueries(t *testing.T) {
	h, _ := setup(t)
	if w := request(t, h, "GET", "/healthz", ""); w.Code != 200 {
		t.Fatal(w.Code)
	}
	w := request(t, h, "POST", "/api/v1/scans", "{}")
	if w.Code != 201 {
		t.Fatalf("create: %d %s", w.Code, w.Body.String())
	}
	for _, path := range []string{"/api/v1/scans", "/api/v1/scans/scan1", "/api/v1/scans/scan1/certificates", "/api/v1/scans/scan1/findings", "/api/v1/certificates/" + strings.Repeat("a", 64)} {
		if x := request(t, h, "GET", path, ""); x.Code != 200 {
			t.Fatalf("%s: %d %s", path, x.Code, x.Body.String())
		}
	}
	certificate := request(t, h, "GET", "/api/v1/certificates/"+strings.Repeat("a", 64), "")
	if !strings.Contains(certificate.Body.String(), `"first_seen":`) || !strings.Contains(certificate.Body.String(), `"last_seen":`) || !strings.Contains(certificate.Body.String(), `"baseline_status":"not_evaluated"`) {
		t.Fatalf("certificate observation metadata missing: %s", certificate.Body.String())
	}
	detail := request(t, h, "GET", "/api/v1/scans/scan1", "")
	var persisted model.Scan
	if err := json.Unmarshal(detail.Body.Bytes(), &persisted); err != nil {
		t.Fatal(err)
	}
	if persisted.RiskScore != 60 || persisted.RiskLevel != "high" {
		t.Fatalf("risk not persisted: %#v", persisted)
	}
}
func TestErrorsAndLargeBody(t *testing.T) {
	h, _ := setup(t)
	cases := []struct {
		path string
		want int
	}{{"/api/v1/certificates/no", 400}, {"/api/v1/scans/missing", 404}, {"/missing", 404}}
	for _, x := range cases {
		if w := request(t, h, "GET", x.path, ""); w.Code != x.want {
			t.Errorf("%s=%d", x.path, w.Code)
		}
	}
	w := request(t, h, "POST", "/api/v1/scans", `{"x":"`+strings.Repeat("a", maxBodyBytes)+`"}`)
	if w.Code != 413 {
		t.Fatalf("large body=%d %s", w.Code, w.Body.String())
	}
	var v any
	if err := json.Unmarshal(w.Body.Bytes(), &v); err != nil {
		t.Fatal(err)
	}
}
func TestValidateListen(t *testing.T) {
	if ValidateListen("127.0.0.1:8787") != nil {
		t.Fatal("loopback rejected")
	}
	if ValidateListen("0.0.0.0:8787") == nil {
		t.Fatal("wildcard accepted")
	}
}

func TestVersionDashboardPaginationAndBaselines(t *testing.T) {
	h, _ := setup(t)
	if w := request(t, h, "GET", "/api/v1/version", ""); w.Code != http.StatusOK || !strings.Contains(w.Body.String(), `"version":"test"`) {
		t.Fatalf("version: %d %s", w.Code, w.Body.String())
	}
	if w := request(t, h, "POST", "/api/v1/scans", "{}"); w.Code != http.StatusCreated {
		t.Fatalf("scan: %d %s", w.Code, w.Body.String())
	}
	for _, path := range []string{
		"/api/v1/dashboard",
		"/api/v1/scans?page=1&page_size=1",
		"/api/v1/certificates?page=1&page_size=1&q=test&sort=subject",
		"/api/v1/findings?page=1&page_size=1",
	} {
		if w := request(t, h, "GET", path, ""); w.Code != http.StatusOK {
			t.Fatalf("%s: %d %s", path, w.Code, w.Body.String())
		}
	}
	if w := request(t, h, "GET", "/api/v1/certificates?page_size=201", ""); w.Code != http.StatusBadRequest {
		t.Fatalf("page limit: %d %s", w.Code, w.Body.String())
	}
	if w := request(t, h, "GET", "/api/v1/certificates?sort=raw_sql", ""); w.Code != http.StatusBadRequest {
		t.Fatalf("sort allowlist: %d %s", w.Code, w.Body.String())
	}
	for _, path := range []string{
		"/api/v1/scans?status=unknown",
		"/api/v1/scans?from=2026-01-02T00:00:00Z&to=2026-01-01T00:00:00Z",
		"/api/v1/certificates?severity=urgent",
		"/api/v1/certificates?ca_type=leaf",
		"/api/v1/certificates?validity=forever",
		"/api/v1/findings?severity=urgent",
	} {
		if w := request(t, h, "GET", path, ""); w.Code != http.StatusBadRequest {
			t.Fatalf("invalid query %s: %d %s", path, w.Code, w.Body.String())
		}
	}
	if w := request(t, h, "POST", "/api/v1/baselines", `{"scan_id":"scan1","id":"approved"}`); w.Code != http.StatusCreated {
		t.Fatalf("baseline: %d %s", w.Code, w.Body.String())
	}
	for _, path := range []string{"/api/v1/baselines", "/api/v1/baselines/approved"} {
		if w := request(t, h, "GET", path, ""); w.Code != http.StatusOK {
			t.Fatalf("%s: %d %s", path, w.Code, w.Body.String())
		}
	}
}

func TestCertificateInstallationView(t *testing.T) {
	h, store := setup(t)
	now := time.Now().UTC()
	scan := model.Scan{
		SchemaVersion: model.SchemaVersion,
		ID:            "installations",
		StartedAt:     now,
		CompletedAt:   now.Add(time.Second),
		Platform:      "test",
		Certificates: []model.Certificate{{
			SHA256:  strings.Repeat("b", 64),
			Subject: "CN=installed-twice",
			Locations: []model.Location{
				{Platform: "test", Store: "root", Scope: "user"},
				{Platform: "test", Store: "root", Scope: "machine"},
			},
		}},
	}
	if err := store.SaveScan(context.Background(), scan); err != nil {
		t.Fatal(err)
	}
	w := request(t, h, "GET", "/api/v1/certificates?scan_id=installations&view=installation&page_size=1", "")
	if w.Code != http.StatusOK {
		t.Fatalf("installation view: %d %s", w.Code, w.Body.String())
	}
	var response struct {
		View         string              `json:"view"`
		Certificates []model.Certificate `json:"certificates"`
		Pagination   struct {
			Total   int  `json:"total"`
			HasMore bool `json:"has_more"`
		} `json:"pagination"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &response); err != nil {
		t.Fatal(err)
	}
	if response.View != "installation" || response.Pagination.Total != 2 || !response.Pagination.HasMore || len(response.Certificates) != 1 || len(response.Certificates[0].Locations) != 1 {
		t.Fatalf("unexpected installation page: %#v", response)
	}
	if w := request(t, h, "GET", "/api/v1/certificates?view=unknown", ""); w.Code != http.StatusBadRequest {
		t.Fatalf("invalid view: %d %s", w.Code, w.Body.String())
	}
}

func TestAuthenticationAndExactCORS(t *testing.T) {
	s, err := storage.Open(filepath.Join(t.TempDir(), "test.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	h := NewWithOptions(s, fakeScanner{}, 1, "test", Options{
		Token:          "secret-token",
		AllowedOrigins: []string{"https://client.example"},
	}).Handler()
	if w := request(t, h, "GET", "/api/v1/version", ""); w.Code != http.StatusUnauthorized || strings.Contains(w.Body.String(), "secret-token") {
		t.Fatalf("unauthorized: %d %s", w.Code, w.Body.String())
	}
	r := httptest.NewRequest("GET", "/api/v1/version", nil)
	r.Header.Set("Authorization", "Bearer secret-token")
	r.Header.Set("Origin", "https://client.example")
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusOK || w.Header().Get("Access-Control-Allow-Origin") != "https://client.example" {
		t.Fatalf("authorized CORS: %d %v %s", w.Code, w.Header(), w.Body.String())
	}
	r = httptest.NewRequest("OPTIONS", "/api/v1/scans", nil)
	r.Header.Set("Origin", "https://client.example")
	w = httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusNoContent {
		t.Fatalf("preflight: %d %s", w.Code, w.Body.String())
	}
	r = httptest.NewRequest("GET", "/api/v1/version", nil)
	r.Header.Set("Origin", "https://evil.example")
	w = httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusForbidden {
		t.Fatalf("denied origin: %d %s", w.Code, w.Body.String())
	}
}

func TestValidateRemoteAccess(t *testing.T) {
	if err := ValidateAccess("127.0.0.1:8787", false, ""); err != nil {
		t.Fatal(err)
	}
	if err := ValidateAccess("0.0.0.0:8787", false, "secret"); err == nil {
		t.Fatal("remote bind accepted without explicit enable")
	}
	if err := ValidateAccess("0.0.0.0:8787", true, ""); err == nil {
		t.Fatal("remote bind accepted without authentication")
	}
	if err := ValidateAccess("0.0.0.0:8787", true, "secret"); err != nil {
		t.Fatal(err)
	}
}

func TestAsyncScanPollingAndConflict(t *testing.T) {
	s, err := storage.Open(filepath.Join(t.TempDir(), "test.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	b := blockingScanner{started: make(chan struct{}), release: make(chan struct{})}
	h := New(s, b, 1, "test").Handler()
	r := httptest.NewRequest("POST", "/api/v1/scans", strings.NewReader("{}"))
	r.Header.Set("Prefer", "respond-async")
	w := httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusAccepted {
		t.Fatalf("async scan=%d %s", w.Code, w.Body.String())
	}
	var accepted struct {
		Job ScanJob `json:"job"`
	}
	if err := json.Unmarshal(w.Body.Bytes(), &accepted); err != nil {
		t.Fatal(err)
	}
	<-b.started
	r = httptest.NewRequest("POST", "/api/v1/scans", strings.NewReader("{}"))
	r.Header.Set("Prefer", "respond-async")
	w = httptest.NewRecorder()
	h.ServeHTTP(w, r)
	if w.Code != http.StatusConflict {
		t.Fatalf("conflict=%d %s", w.Code, w.Body.String())
	}
	close(b.release)
	deadline := time.Now().Add(2 * time.Second)
	for time.Now().Before(deadline) {
		w = request(t, h, "GET", "/api/v1/scan-jobs/"+accepted.Job.ID, "")
		if strings.Contains(w.Body.String(), `"status":"completed"`) {
			return
		}
		time.Sleep(10 * time.Millisecond)
	}
	t.Fatalf("job did not complete: %s", w.Body.String())
}

func TestConcurrentScanLimit(t *testing.T) {
	s, err := storage.Open(filepath.Join(t.TempDir(), "test.db"))
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	b := blockingScanner{started: make(chan struct{}), release: make(chan struct{})}
	h := New(s, b, 1, "test").Handler()
	done := make(chan *httptest.ResponseRecorder, 1)
	go func() { done <- request(t, h, "POST", "/api/v1/scans", "{}") }()
	<-b.started
	if w := request(t, h, "POST", "/api/v1/scans", "{}"); w.Code != 429 {
		t.Fatalf("second scan=%d", w.Code)
	}
	close(b.release)
	if w := <-done; w.Code != 201 {
		t.Fatalf("first scan=%d %s", w.Code, w.Body.String())
	}
}

func TestServerShutdown(t *testing.T) {
	h, _ := setup(t)
	srv := Server("127.0.0.1:0", h)
	ln, err := net.Listen("tcp", srv.Addr)
	if err != nil {
		t.Fatal(err)
	}
	done := make(chan error, 1)
	go func() { done <- srv.Serve(ln) }()
	ctx, cancel := context.WithTimeout(context.Background(), time.Second)
	defer cancel()
	if err := Shutdown(ctx, srv); err != nil {
		t.Fatal(err)
	}
	if err := <-done; err != http.ErrServerClosed {
		t.Fatalf("serve result %v", err)
	}
}
