package storage

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"time"

	"github.com/ppaet/certstore-sentry/internal/baseline"
	"github.com/ppaet/certstore-sentry/internal/model"
	_ "modernc.org/sqlite"
)

type Store struct{ db *sql.DB }

var ErrNoScans = errors.New("no scans available")

func Open(path string) (*Store, error) {
	db, err := sql.Open("sqlite", path)
	if err != nil {
		return nil, err
	}
	db.SetMaxOpenConns(1)
	s := &Store{db}
	ctx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err = s.migrate(ctx); err != nil {
		db.Close()
		return nil, err
	}
	if _, err = s.db.ExecContext(ctx, "PRAGMA foreign_keys=ON; PRAGMA busy_timeout=5000; PRAGMA journal_mode=WAL;"); err != nil {
		db.Close()
		return nil, err
	}
	return s, nil
}
func (s *Store) Close() error { return s.db.Close() }
func (s *Store) migrate(ctx context.Context) error {
	var v int
	if err := s.db.QueryRowContext(ctx, "PRAGMA user_version").Scan(&v); err != nil {
		return err
	}
	if v > 2 {
		return fmt.Errorf("database schema %d is newer than supported", v)
	}
	if v == 0 {
		_, err := s.db.ExecContext(ctx, `BEGIN;
CREATE TABLE scans(id TEXT PRIMARY KEY,schema_version TEXT NOT NULL,started_at TEXT NOT NULL,completed_at TEXT NOT NULL,platform TEXT NOT NULL,warnings_json TEXT NOT NULL);
CREATE TABLE certificates(scan_id TEXT NOT NULL,fingerprint TEXT NOT NULL,data_json TEXT NOT NULL,PRIMARY KEY(scan_id,fingerprint),FOREIGN KEY(scan_id) REFERENCES scans(id) ON DELETE CASCADE);
CREATE TABLE findings(scan_id TEXT NOT NULL,rule_id TEXT NOT NULL,fingerprint TEXT NOT NULL,data_json TEXT NOT NULL,FOREIGN KEY(scan_id) REFERENCES scans(id) ON DELETE CASCADE);
CREATE INDEX findings_scan_idx ON findings(scan_id); CREATE INDEX certificates_fp_idx ON certificates(fingerprint);
CREATE TABLE baselines(id TEXT PRIMARY KEY,created_at TEXT NOT NULL,data_json TEXT NOT NULL);
PRAGMA user_version=1; COMMIT;`)
		if err != nil {
			return err
		}
		v = 1
	}
	if v == 1 {
		_, err := s.db.ExecContext(ctx, "BEGIN; ALTER TABLE scans ADD COLUMN risk_score INTEGER NOT NULL DEFAULT 0; ALTER TABLE scans ADD COLUMN risk_level TEXT NOT NULL DEFAULT ''; PRAGMA user_version=2; COMMIT;")
		return err
	}
	return nil
}
func (s *Store) SaveScan(ctx context.Context, scan model.Scan) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer tx.Rollback()
	warnings, _ := json.Marshal(scan.Warnings)
	if _, err = tx.ExecContext(ctx, "INSERT INTO scans(id,schema_version,started_at,completed_at,platform,warnings_json,risk_score,risk_level) VALUES(?,?,?,?,?,?,?,?)", scan.ID, scan.SchemaVersion, scan.StartedAt.Format(time.RFC3339Nano), scan.CompletedAt.Format(time.RFC3339Nano), scan.Platform, string(warnings), scan.RiskScore, scan.RiskLevel); err != nil {
		return err
	}
	for _, c := range scan.Certificates {
		b, _ := json.Marshal(c)
		if _, err = tx.ExecContext(ctx, "INSERT INTO certificates(scan_id,fingerprint,data_json) VALUES(?,?,?)", scan.ID, c.SHA256, string(b)); err != nil {
			return err
		}
	}
	for _, f := range scan.Findings {
		b, _ := json.Marshal(f)
		if _, err = tx.ExecContext(ctx, "INSERT INTO findings(scan_id,rule_id,fingerprint,data_json) VALUES(?,?,?,?)", scan.ID, f.RuleID, f.Fingerprint, string(b)); err != nil {
			return err
		}
	}
	return tx.Commit()
}
func (s *Store) GetScan(ctx context.Context, id string) (model.Scan, error) {
	var x model.Scan
	var started, completed, warnings string
	err := s.db.QueryRowContext(ctx, "SELECT id,schema_version,started_at,completed_at,platform,warnings_json,risk_score,risk_level FROM scans WHERE id=?", id).Scan(&x.ID, &x.SchemaVersion, &started, &completed, &x.Platform, &warnings, &x.RiskScore, &x.RiskLevel)
	if err != nil {
		return x, err
	}
	x.StartedAt, _ = time.Parse(time.RFC3339Nano, started)
	x.CompletedAt, _ = time.Parse(time.RFC3339Nano, completed)
	json.Unmarshal([]byte(warnings), &x.Warnings)
	x.Certificates, err = s.scanCertificates(ctx, id)
	if err != nil {
		return x, err
	}
	x.Findings, err = s.scanFindings(ctx, id)
	return x, err
}
func (s *Store) scanCertificates(ctx context.Context, id string) ([]model.Certificate, error) {
	rows, err := s.db.QueryContext(ctx, "SELECT data_json FROM certificates WHERE scan_id=? ORDER BY fingerprint", id)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := make([]model.Certificate, 0)
	for rows.Next() {
		var raw string
		var c model.Certificate
		if err = rows.Scan(&raw); err != nil {
			return nil, err
		}
		if err = json.Unmarshal([]byte(raw), &c); err != nil {
			return nil, err
		}
		out = append(out, c)
	}
	return out, rows.Err()
}
func (s *Store) scanFindings(ctx context.Context, id string) ([]model.Finding, error) {
	rows, err := s.db.QueryContext(ctx, "SELECT data_json FROM findings WHERE scan_id=? ORDER BY fingerprint,rule_id", id)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := make([]model.Finding, 0)
	for rows.Next() {
		var raw string
		var f model.Finding
		if err = rows.Scan(&raw); err != nil {
			return nil, err
		}
		if err = json.Unmarshal([]byte(raw), &f); err != nil {
			return nil, err
		}
		out = append(out, f)
	}
	return out, rows.Err()
}

type ScanSummary struct {
	ID               string `json:"id"`
	StartedAt        string `json:"started_at"`
	CompletedAt      string `json:"completed_at"`
	Platform         string `json:"platform"`
	Status           string `json:"status"`
	CertificateCount int    `json:"certificate_count"`
	FindingCount     int    `json:"finding_count"`
	RiskScore        int    `json:"risk_score"`
	RiskLevel        string `json:"risk_level"`
}

func (s *Store) ListScans(ctx context.Context) ([]ScanSummary, error) {
	rows, err := s.db.QueryContext(ctx, `SELECT s.id,s.started_at,s.completed_at,s.platform,
(SELECT COUNT(*) FROM certificates c WHERE c.scan_id=s.id),
(SELECT COUNT(*) FROM findings f WHERE f.scan_id=s.id),s.risk_score,s.risk_level
FROM scans s ORDER BY s.started_at DESC LIMIT 1000`)
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := make([]ScanSummary, 0)
	for rows.Next() {
		x := ScanSummary{Status: "completed"}
		if err = rows.Scan(&x.ID, &x.StartedAt, &x.CompletedAt, &x.Platform, &x.CertificateCount, &x.FindingCount, &x.RiskScore, &x.RiskLevel); err != nil {
			return nil, err
		}
		out = append(out, x)
	}
	return out, rows.Err()
}

type BaselineSummary struct {
	ID        string `json:"id"`
	CreatedAt string `json:"created_at"`
	Entries   int    `json:"entry_count"`
	Digest    string `json:"digest"`
}

func (s *Store) ListBaselines(ctx context.Context) ([]BaselineSummary, error) {
	rows, err := s.db.QueryContext(ctx, "SELECT id,created_at,data_json FROM baselines ORDER BY created_at DESC,id")
	if err != nil {
		return nil, err
	}
	defer rows.Close()
	out := make([]BaselineSummary, 0)
	for rows.Next() {
		var x BaselineSummary
		var raw string
		if err = rows.Scan(&x.ID, &x.CreatedAt, &raw); err != nil {
			return nil, err
		}
		var b baseline.File
		if err = json.Unmarshal([]byte(raw), &b); err != nil {
			return nil, err
		}
		x.Entries = len(b.Entries)
		x.Digest = b.Digest
		out = append(out, x)
	}
	return out, rows.Err()
}
func (s *Store) GetCertificate(ctx context.Context, fp string) (model.Certificate, error) {
	var raw string
	err := s.db.QueryRowContext(ctx, `SELECT c.data_json FROM certificates c
JOIN scans s ON s.id=c.scan_id WHERE c.fingerprint=? ORDER BY s.completed_at DESC LIMIT 1`, fp).Scan(&raw)
	var c model.Certificate
	if err == nil {
		err = json.Unmarshal([]byte(raw), &c)
	}
	return c, err
}

type CertificateObservation struct {
	FirstSeen string `json:"first_seen"`
	LastSeen  string `json:"last_seen"`
}

func (s *Store) GetCertificateObservation(ctx context.Context, fp string) (CertificateObservation, error) {
	var observation CertificateObservation
	err := s.db.QueryRowContext(ctx, `SELECT MIN(s.completed_at),MAX(s.completed_at)
FROM certificates c JOIN scans s ON s.id=c.scan_id WHERE c.fingerprint=?`, fp).
		Scan(&observation.FirstSeen, &observation.LastSeen)
	return observation, err
}
func (s *Store) SaveBaseline(ctx context.Context, id string, b baseline.File) error {
	raw, err := json.Marshal(b)
	if err != nil {
		return err
	}
	_, err = s.db.ExecContext(ctx, "INSERT INTO baselines(id,created_at,data_json) VALUES(?,?,?)", id, b.CreatedAt.Format(time.RFC3339Nano), string(raw))
	return err
}
func (s *Store) GetBaseline(ctx context.Context, id string) (baseline.File, error) {
	var raw string
	err := s.db.QueryRowContext(ctx, "SELECT data_json FROM baselines WHERE id=?", id).Scan(&raw)
	var b baseline.File
	if err == nil {
		err = json.Unmarshal([]byte(raw), &b)
	}
	if err == nil {
		err = baseline.Verify(b)
	}
	return b, err
}
func IsNotFound(err error) bool { return err == sql.ErrNoRows }
