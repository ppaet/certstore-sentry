package config

import (
	"fmt"
	"net/url"
	"os"
	"time"

	"gopkg.in/yaml.v3"
)

type Config struct {
	Scan struct {
		Paths        []string      `yaml:"paths"`
		MaxFileBytes int64         `yaml:"max_file_bytes"`
		MaxFiles     int           `yaml:"max_files"`
		MaxDepth     int           `yaml:"max_depth"`
		Timeout      time.Duration `yaml:"-"`
		TimeoutText  string        `yaml:"timeout"`
		RedactPaths  bool          `yaml:"redact_paths"`
	} `yaml:"scan"`
	Analysis struct {
		ExpiringDays    int            `yaml:"expiring_days"`
		MaxValidityDays int            `yaml:"max_validity_days"`
		SeverityWeights map[string]int `yaml:"severity_weights"`
	} `yaml:"analysis"`
	API struct {
		Listen             string   `yaml:"listen"`
		Database           string   `yaml:"database"`
		MaxConcurrentScans int      `yaml:"max_concurrent_scans"`
		RemoteEnabled      bool     `yaml:"remote_enabled"`
		TokenEnv           string   `yaml:"token_env"`
		AllowedOrigins     []string `yaml:"allowed_origins"`
	} `yaml:"api"`
}

func Default() Config {
	var c Config
	c.Scan.MaxFileBytes = 4 << 20
	c.Scan.MaxFiles = 10000
	c.Scan.MaxDepth = 6
	c.Scan.Timeout = 2 * time.Minute
	c.Analysis.ExpiringDays = 30
	c.Analysis.MaxValidityDays = 8250
	c.Analysis.SeverityWeights = map[string]int{"info": 0, "low": 5, "medium": 25, "high": 60, "critical": 100}
	c.API.Listen = "127.0.0.1:8787"
	c.API.Database = "certstore-sentry.db"
	c.API.MaxConcurrentScans = 1
	c.API.TokenEnv = "CERTSTORE_SENTRY_API_TOKEN"
	return c
}

func Load(path string) (Config, error) {
	c := Default()
	if path == "" {
		return c, nil
	}
	b, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	if err := yaml.Unmarshal(b, &c); err != nil {
		return c, fmt.Errorf("parse config: %w", err)
	}
	if c.Scan.TimeoutText != "" {
		c.Scan.Timeout, err = time.ParseDuration(c.Scan.TimeoutText)
		if err != nil {
			return c, fmt.Errorf("scan timeout: %w", err)
		}
	}
	if c.Scan.MaxFileBytes <= 0 || c.Scan.MaxFileBytes > 64<<20 || c.Scan.MaxFiles <= 0 || c.Scan.MaxFiles > 100000 || c.Scan.MaxDepth < 0 || c.Scan.MaxDepth > 32 {
		return c, fmt.Errorf("unsafe scan limits")
	}
	if c.API.MaxConcurrentScans < 1 || c.API.MaxConcurrentScans > 32 {
		return c, fmt.Errorf("invalid API concurrency")
	}
	if c.API.TokenEnv == "" {
		return c, fmt.Errorf("API token_env must not be empty")
	}
	for _, origin := range c.API.AllowedOrigins {
		if origin == "*" {
			return c, fmt.Errorf("wildcard CORS origins are not allowed")
		}
		parsed, parseErr := url.Parse(origin)
		if parseErr != nil || parsed.Host == "" || parsed.Scheme != "http" && parsed.Scheme != "https" || parsed.Path != "" || parsed.RawQuery != "" || parsed.Fragment != "" || parsed.User != nil {
			return c, fmt.Errorf("invalid CORS origin %q", origin)
		}
	}
	for name, weight := range c.Analysis.SeverityWeights {
		if weight < 0 || weight > 100 {
			return c, fmt.Errorf("invalid severity weight %s", name)
		}
	}
	return c, nil
}
