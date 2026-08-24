package storage

import (
	"database/sql"
	"path/filepath"
	"testing"
)

func TestMigrateV1RiskFields(t *testing.T) {
	path := filepath.Join(t.TempDir(), "v1.db")
	db, err := sql.Open("sqlite", path)
	if err != nil {
		t.Fatal(err)
	}
	_, err = db.Exec("CREATE TABLE scans(id TEXT PRIMARY KEY,schema_version TEXT NOT NULL,started_at TEXT NOT NULL,completed_at TEXT NOT NULL,platform TEXT NOT NULL,warnings_json TEXT NOT NULL); PRAGMA user_version=1;")
	if err != nil {
		t.Fatal(err)
	}
	db.Close()
	s, err := Open(path)
	if err != nil {
		t.Fatal(err)
	}
	defer s.Close()
	var v int
	if err = s.db.QueryRow("PRAGMA user_version").Scan(&v); err != nil || v != 2 {
		t.Fatalf("version=%d err=%v", v, err)
	}
	cols, err := s.db.Query("PRAGMA table_info(scans)")
	if err != nil {
		t.Fatal(err)
	}
	defer cols.Close()
	seen := map[string]bool{}
	for cols.Next() {
		var cid, notnull, pk int
		var name, typ string
		var defaultValue any
		if err = cols.Scan(&cid, &name, &typ, &notnull, &defaultValue, &pk); err != nil {
			t.Fatal(err)
		}
		seen[name] = true
	}
	if !seen["risk_score"] || !seen["risk_level"] {
		t.Fatalf("columns=%v", seen)
	}
}
