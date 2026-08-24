package api

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"net/http"
	"sort"
	"strconv"
	"strings"
	"time"

	"github.com/ppaet/certstore-sentry/internal/baseline"
	"github.com/ppaet/certstore-sentry/internal/collector"
	"github.com/ppaet/certstore-sentry/internal/model"
	"github.com/ppaet/certstore-sentry/internal/storage"
)

type pageSpec struct {
	page int
	size int
}

func parsePage(w http.ResponseWriter, r *http.Request) (pageSpec, bool) {
	p := pageSpec{page: 1, size: 50}
	var err error
	if raw := r.URL.Query().Get("page"); raw != "" {
		p.page, err = strconv.Atoi(raw)
		if err != nil || p.page < 1 {
			writeError(w, http.StatusBadRequest, "invalid_page", "page must be a positive integer")
			return p, false
		}
	}
	if raw := r.URL.Query().Get("page_size"); raw != "" {
		p.size, err = strconv.Atoi(raw)
		if err != nil || p.size < 1 || p.size > 200 {
			writeError(w, http.StatusBadRequest, "invalid_page_size", "page_size must be between 1 and 200")
			return p, false
		}
	}
	return p, true
}

func pageBounds(total int, p pageSpec) (int, int) {
	start := (p.page - 1) * p.size
	if start > total {
		start = total
	}
	end := start + p.size
	if end > total {
		end = total
	}
	return start, end
}

func pageMeta(total int, p pageSpec) map[string]any {
	return map[string]any{"page": p.page, "page_size": p.size, "total": total, "has_more": p.page*p.size < total}
}

func (a *API) listScans(w http.ResponseWriter, r *http.Request) {
	p, ok := parsePage(w, r)
	if !ok {
		return
	}
	items, err := a.store.ListScans(r.Context())
	if err != nil {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
		return
	}
	status := r.URL.Query().Get("status")
	if status != "" && !allowed(status, "completed", "running", "failed") {
		writeError(w, http.StatusBadRequest, "invalid_status", "status must be completed, running, or failed")
		return
	}
	from, fromOK := parseOptionalTime(w, r.URL.Query().Get("from"), "from")
	if !fromOK {
		return
	}
	to, toOK := parseOptionalTime(w, r.URL.Query().Get("to"), "to")
	if !toOK {
		return
	}
	if !from.IsZero() && !to.IsZero() && from.After(to) {
		writeError(w, http.StatusBadRequest, "invalid_time_range", "from must not be after to")
		return
	}
	filtered := make([]storage.ScanSummary, 0, len(items))
	for _, item := range items {
		if status != "" && status != item.Status {
			continue
		}
		started, _ := time.Parse(time.RFC3339Nano, item.StartedAt)
		if !from.IsZero() && started.Before(from) || !to.IsZero() && started.After(to) {
			continue
		}
		filtered = append(filtered, item)
	}
	start, end := pageBounds(len(filtered), p)
	writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "scans": filtered[start:end], "pagination": pageMeta(len(filtered), p)})
}

func parseOptionalTime(w http.ResponseWriter, raw, name string) (time.Time, bool) {
	if raw == "" {
		return time.Time{}, true
	}
	t, err := time.Parse(time.RFC3339, raw)
	if err != nil {
		writeError(w, http.StatusBadRequest, "invalid_time", name+" must be RFC 3339")
		return time.Time{}, false
	}
	return t, true
}

func (a *API) selectedScan(ctx context.Context, id string) (model.Scan, error) {
	if id != "" {
		return a.store.GetScan(ctx, id)
	}
	items, err := a.store.ListScans(ctx)
	if err != nil {
		return model.Scan{}, err
	}
	if len(items) == 0 {
		return model.Scan{}, storage.ErrNoScans
	}
	return a.store.GetScan(ctx, items[0].ID)
}

func (a *API) certificates(w http.ResponseWriter, r *http.Request) {
	p, ok := parsePage(w, r)
	if !ok {
		return
	}
	view := defaultString(r.URL.Query().Get("view"), "certificate")
	if !allowed(view, "certificate", "installation") {
		writeError(w, http.StatusBadRequest, "invalid_view", "view must be certificate or installation")
		return
	}
	scan, err := a.selectedScan(r.Context(), r.URL.Query().Get("scan_id"))
	if err == storage.ErrNoScans {
		writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "scan_id": "", "certificates": []model.Certificate{}, "pagination": pageMeta(0, p)})
		return
	}
	if storage.IsNotFound(err) {
		writeError(w, http.StatusNotFound, "not_found", "scan not found")
		return
	}
	if err != nil {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
		return
	}
	q := strings.ToLower(r.URL.Query().Get("q"))
	severity := strings.ToLower(r.URL.Query().Get("severity"))
	if severity != "" && !allowed(severity, "critical", "high", "medium", "low", "info", "needs_review") {
		writeError(w, http.StatusBadRequest, "invalid_severity", "unsupported certificate severity")
		return
	}
	if caType := r.URL.Query().Get("ca_type"); caType != "" && !allowed(caType, "root", "intermediate", "end_entity") {
		writeError(w, http.StatusBadRequest, "invalid_ca_type", "ca_type must be root, intermediate, or end_entity")
		return
	}
	if validity := r.URL.Query().Get("validity"); validity != "" && !allowed(validity, "expired", "not_yet_valid", "expiring_30", "valid") {
		writeError(w, http.StatusBadRequest, "invalid_validity", "unsupported validity filter")
		return
	}
	severityByFP := make(map[string]string)
	for _, f := range scan.Findings {
		if severityRank(f.Severity) > severityRank(severityByFP[f.Fingerprint]) {
			severityByFP[f.Fingerprint] = f.Severity
		}
	}
	filtered := make([]model.Certificate, 0, len(scan.Certificates))
	for _, cert := range scan.Certificates {
		cert.PEM = ""
		if q != "" && !containsAny(strings.ToLower(cert.Subject), strings.ToLower(cert.Issuer), strings.ToLower(cert.SerialNumber), strings.ToLower(cert.SHA256), q) {
			continue
		}
		if severity != "" && severityByFP[cert.SHA256] != severity {
			continue
		}
		if !matchesCertificateFilters(cert, r) {
			continue
		}
		filtered = append(filtered, cert)
	}
	if view == "installation" {
		installations := make([]model.Certificate, 0, len(filtered))
		for _, cert := range filtered {
			for _, location := range cert.Locations {
				item := cert
				item.Locations = []model.Location{location}
				installations = append(installations, item)
			}
		}
		filtered = installations
	}
	sortField := r.URL.Query().Get("sort")
	if sortField == "" {
		sortField = "sha256"
	}
	if !allowed(sortField, "sha256", "subject", "issuer", "not_after", "not_before", "collected_at") {
		writeError(w, http.StatusBadRequest, "invalid_sort", "unsupported certificate sort field")
		return
	}
	desc := strings.EqualFold(r.URL.Query().Get("order"), "desc")
	if order := r.URL.Query().Get("order"); order != "" && order != "asc" && order != "desc" {
		writeError(w, http.StatusBadRequest, "invalid_order", "order must be asc or desc")
		return
	}
	sort.SliceStable(filtered, func(i, j int) bool {
		left, right := certificateSortValue(filtered[i], sortField), certificateSortValue(filtered[j], sortField)
		if desc {
			return left > right
		}
		return left < right
	})
	start, end := pageBounds(len(filtered), p)
	writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "scan_id": scan.ID, "view": view, "certificates": filtered[start:end], "pagination": pageMeta(len(filtered), p)})
}

func matchesCertificateFilters(c model.Certificate, r *http.Request) bool {
	query := r.URL.Query()
	if platform := query.Get("platform"); platform != "" && !locationMatch(c.Locations, func(l model.Location) bool { return l.Platform == platform }) {
		return false
	}
	if store := query.Get("store"); store != "" && !locationMatch(c.Locations, func(l model.Location) bool { return strings.EqualFold(l.Store, store) }) {
		return false
	}
	if scope := query.Get("scope"); scope != "" && !locationMatch(c.Locations, func(l model.Location) bool { return strings.EqualFold(l.Scope, scope) }) {
		return false
	}
	if caType := query.Get("ca_type"); caType != "" {
		matches := caType == "root" && c.IsCA && c.SelfSigned || caType == "intermediate" && c.IsCA && !c.SelfSigned || caType == "end_entity" && !c.IsCA
		if !matches {
			return false
		}
	}
	if algorithm := strings.ToLower(query.Get("algorithm")); algorithm != "" && !strings.Contains(strings.ToLower(c.SignatureAlgorithm+" "+c.PublicKeyAlgorithm+" "+c.Curve), algorithm) {
		return false
	}
	if validity := query.Get("validity"); validity != "" {
		now := time.Now().UTC()
		matches := validity == "expired" && c.NotAfter.Before(now) || validity == "not_yet_valid" && c.NotBefore.After(now) || validity == "expiring_30" && !c.NotAfter.Before(now) && c.NotAfter.Before(now.Add(30*24*time.Hour)) || validity == "valid" && !c.NotBefore.After(now) && !c.NotAfter.Before(now)
		if !matches {
			return false
		}
	}
	return true
}

func locationMatch(locations []model.Location, fn func(model.Location) bool) bool {
	for _, location := range locations {
		if fn(location) {
			return true
		}
	}
	return false
}

func certificateSortValue(c model.Certificate, field string) string {
	switch field {
	case "subject":
		return strings.ToLower(c.Subject)
	case "issuer":
		return strings.ToLower(c.Issuer)
	case "not_after":
		return c.NotAfter.Format(time.RFC3339Nano)
	case "not_before":
		return c.NotBefore.Format(time.RFC3339Nano)
	case "collected_at":
		return c.CollectedAt.Format(time.RFC3339Nano)
	default:
		return c.SHA256
	}
}

func (a *API) findings(w http.ResponseWriter, r *http.Request) {
	p, ok := parsePage(w, r)
	if !ok {
		return
	}
	scan, err := a.selectedScan(r.Context(), r.URL.Query().Get("scan_id"))
	if err == storage.ErrNoScans {
		writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "scan_id": "", "findings": []model.Finding{}, "pagination": pageMeta(0, p)})
		return
	}
	if storage.IsNotFound(err) {
		writeError(w, http.StatusNotFound, "not_found", "scan not found")
		return
	}
	if err != nil {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
		return
	}
	q := strings.ToLower(r.URL.Query().Get("q"))
	severity := strings.ToLower(r.URL.Query().Get("severity"))
	if severity != "" && !allowed(severity, "critical", "high", "medium", "low", "info", "needs_review") {
		writeError(w, http.StatusBadRequest, "invalid_severity", "unsupported finding severity")
		return
	}
	ruleID := strings.ToUpper(r.URL.Query().Get("rule_id"))
	platform := r.URL.Query().Get("platform")
	filtered := make([]model.Finding, 0, len(scan.Findings))
	for _, finding := range scan.Findings {
		if severity != "" && finding.Severity != severity || ruleID != "" && finding.RuleID != ruleID {
			continue
		}
		if platform != "" && !locationMatch(finding.Locations, func(l model.Location) bool { return l.Platform == platform }) {
			continue
		}
		if q != "" && !containsAny(strings.ToLower(finding.RuleID), strings.ToLower(finding.Title), strings.ToLower(finding.Fact), strings.ToLower(finding.Fingerprint), q) {
			continue
		}
		filtered = append(filtered, finding)
	}
	start, end := pageBounds(len(filtered), p)
	writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "scan_id": scan.ID, "findings": filtered[start:end], "pagination": pageMeta(len(filtered), p)})
}

func (a *API) dashboard(w http.ResponseWriter, r *http.Request) {
	summaries, err := a.store.ListScans(r.Context())
	if err != nil {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
		return
	}
	if len(summaries) == 0 {
		writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "has_data": false, "recent_scans": summaries})
		return
	}
	scan, err := a.store.GetScan(r.Context(), summaries[0].ID)
	if err != nil {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
		return
	}
	now := time.Now().UTC()
	types := map[string]int{"root_ca": 0, "intermediate_ca": 0, "end_entity": 0}
	severity := map[string]int{"critical": 0, "high": 0, "medium": 0, "low": 0, "info": 0, "needs_review": 0}
	validity := map[string]int{"expired": 0, "expiring_30": 0, "expiring_60": 0, "expiring_90": 0, "not_yet_valid": 0}
	stores, signatures, publicKeys := map[string]int{}, map[string]int{}, map[string]int{}
	installations := 0
	for _, cert := range scan.Certificates {
		switch {
		case cert.IsCA && cert.SelfSigned:
			types["root_ca"]++
		case cert.IsCA:
			types["intermediate_ca"]++
		default:
			types["end_entity"]++
		}
		installations += len(cert.Locations)
		for _, loc := range cert.Locations {
			stores[loc.Scope+"/"+loc.Store]++
		}
		signatures[cert.SignatureAlgorithm]++
		publicKeys[cert.PublicKeyAlgorithm]++
		remaining := cert.NotAfter.Sub(now)
		switch {
		case cert.NotBefore.After(now):
			validity["not_yet_valid"]++
		case remaining < 0:
			validity["expired"]++
		case remaining <= 30*24*time.Hour:
			validity["expiring_30"]++
		case remaining <= 60*24*time.Hour:
			validity["expiring_60"]++
		case remaining <= 90*24*time.Hour:
			validity["expiring_90"]++
		}
	}
	for _, finding := range scan.Findings {
		severity[finding.Severity]++
	}
	recent := summaries
	if len(recent) > 10 {
		recent = recent[:10]
	}
	changes := []baseline.Change{}
	if len(summaries) > 1 {
		previous, previousErr := a.store.GetScan(r.Context(), summaries[1].ID)
		if previousErr == nil {
			changes = baseline.Diff(baseline.Create(previous.Certificates, a.version, previous.CompletedAt), scan.Certificates)
		}
	}
	if len(changes) > 20 {
		changes = changes[:20]
	}
	writeJSON(w, http.StatusOK, map[string]any{
		"schema_version": model.SchemaVersion, "has_data": true, "latest_scan": summaries[0],
		"certificate_count": len(scan.Certificates), "installation_count": installations,
		"certificate_types": types, "severity_counts": severity, "validity_counts": validity,
		"store_distribution": stores, "signature_algorithms": signatures, "public_key_algorithms": publicKeys,
		"recent_changes": changes, "recent_scans": recent,
	})
}

func (a *API) startAsyncScan(w http.ResponseWriter, storeName, scope string) {
	id := randomID()
	job := ScanJob{ID: id, Status: "running", StartedAt: time.Now().UTC()}
	a.jobsMu.Lock()
	a.jobs[id] = job
	a.jobsMu.Unlock()
	go func() {
		defer func() { <-a.sem }()
		ctx, cancel := context.WithTimeout(context.Background(), 10*time.Minute)
		defer cancel()
		scan, err := a.scanner.Scan(ctx, collector.Options{Store: storeName, Scope: scope})
		if err == nil {
			err = a.store.SaveScan(ctx, scan)
		}
		finished := time.Now().UTC()
		a.jobsMu.Lock()
		job := a.jobs[id]
		job.CompletedAt = &finished
		if err != nil {
			job.Status = "failed"
			job.Error = err.Error()
		} else {
			job.Status = "completed"
			job.ScanID = scan.ID
		}
		a.jobs[id] = job
		a.jobsMu.Unlock()
	}()
	writeJSON(w, http.StatusAccepted, map[string]any{"schema_version": model.SchemaVersion, "job": job})
}

func (a *API) scanJob(w http.ResponseWriter, r *http.Request, id string) {
	if r.Method != http.MethodGet {
		method(w)
		return
	}
	a.jobsMu.RLock()
	job, ok := a.jobs[id]
	a.jobsMu.RUnlock()
	if !ok {
		writeError(w, http.StatusNotFound, "not_found", "scan job not found")
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "job": job})
}

func (a *API) scanDiff(w http.ResponseWriter, r *http.Request) {
	fromID, toID := r.URL.Query().Get("from_scan"), r.URL.Query().Get("to_scan")
	if fromID == "" || toID == "" {
		writeError(w, http.StatusBadRequest, "invalid_request", "from_scan and to_scan are required")
		return
	}
	from, err := a.store.GetScan(r.Context(), fromID)
	if err != nil {
		a.scanLookupError(w, err, "from scan")
		return
	}
	to, err := a.store.GetScan(r.Context(), toID)
	if err != nil {
		a.scanLookupError(w, err, "to scan")
		return
	}
	changes := baseline.Diff(baseline.Create(from.Certificates, a.version, from.CompletedAt), to.Certificates)
	writeJSON(w, http.StatusOK, map[string]any{"schema_version": model.SchemaVersion, "from_scan": fromID, "to_scan": toID, "changes": changes})
}

func (a *API) scanLookupError(w http.ResponseWriter, err error, label string) {
	if storage.IsNotFound(err) {
		writeError(w, http.StatusNotFound, "not_found", label+" not found")
	} else {
		writeError(w, http.StatusInternalServerError, "storage_error", err.Error())
	}
}

func randomID() string {
	var data [12]byte
	if _, err := rand.Read(data[:]); err != nil {
		return strconv.FormatInt(time.Now().UnixNano(), 16)
	}
	return hex.EncodeToString(data[:])
}

func severityRank(value string) int {
	return map[string]int{"info": 1, "low": 2, "needs_review": 3, "medium": 3, "high": 4, "critical": 5}[value]
}

func containsAny(values ...string) bool {
	needle := values[len(values)-1]
	for _, value := range values[:len(values)-1] {
		if strings.Contains(value, needle) {
			return true
		}
	}
	return false
}

func allowed(value string, values ...string) bool {
	for _, candidate := range values {
		if value == candidate {
			return true
		}
	}
	return false
}

func defaultString(value, fallback string) string {
	if value == "" {
		return fallback
	}
	return value
}
