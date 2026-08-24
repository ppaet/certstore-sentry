package model

import "time"

const SchemaVersion = "1.0"

type Location struct {
	Platform    string `json:"platform"`
	Store       string `json:"store"`
	Scope       string `json:"scope"`
	SourceType  string `json:"source_type,omitempty"`
	Source      string `json:"source,omitempty"`
	TrustStatus string `json:"trust_status,omitempty"`
	Distrusted  bool   `json:"distrusted,omitempty"`
}

type Certificate struct {
	SHA256                string     `json:"sha256"`
	SHA1                  string     `json:"sha1"`
	DERHash               string     `json:"der_hash"`
	Subject               string     `json:"subject"`
	Issuer                string     `json:"issuer"`
	SerialNumber          string     `json:"serial_number"`
	SubjectKeyID          string     `json:"subject_key_id,omitempty"`
	AuthorityKeyID        string     `json:"authority_key_id,omitempty"`
	NotBefore             time.Time  `json:"not_before"`
	NotAfter              time.Time  `json:"not_after"`
	SignatureAlgorithm    string     `json:"signature_algorithm"`
	PublicKeyAlgorithm    string     `json:"public_key_algorithm"`
	KeyBits               int        `json:"key_bits,omitempty"`
	Curve                 string     `json:"curve,omitempty"`
	BasicConstraintsValid bool       `json:"basic_constraints_valid"`
	IsCA                  bool       `json:"is_ca"`
	KeyUsage              []string   `json:"key_usage,omitempty"`
	ExtendedKeyUsage      []string   `json:"extended_key_usage,omitempty"`
	DNSNames              []string   `json:"dns_names,omitempty"`
	IPAddresses           []string   `json:"ip_addresses,omitempty"`
	EmailAddresses        []string   `json:"email_addresses,omitempty"`
	URIs                  []string   `json:"uris,omitempty"`
	SelfSigned            bool       `json:"self_signed"`
	Locations             []Location `json:"locations"`
	Collector             string     `json:"collector"`
	CollectedAt           time.Time  `json:"collected_at"`
	Warnings              []string   `json:"warnings,omitempty"`
	ParseError            string     `json:"parse_error,omitempty"`
	PEM                   string     `json:"pem,omitempty"`
}

type Finding struct {
	RuleID       string         `json:"rule_id"`
	Title        string         `json:"title"`
	Severity     string         `json:"severity"`
	Confidence   string         `json:"confidence"`
	Fact         string         `json:"fact"`
	Risk         string         `json:"risk"`
	Evidence     map[string]any `json:"evidence,omitempty"`
	Fingerprint  string         `json:"fingerprint"`
	Locations    []Location     `json:"locations,omitempty"`
	Review       string         `json:"review"`
	Suppressible bool           `json:"suppressible"`
}

type Scan struct {
	SchemaVersion string        `json:"schema_version"`
	ID            string        `json:"id"`
	StartedAt     time.Time     `json:"started_at"`
	CompletedAt   time.Time     `json:"completed_at"`
	Platform      string        `json:"platform"`
	Certificates  []Certificate `json:"certificates"`
	Findings      []Finding     `json:"findings"`
	RiskScore     int           `json:"risk_score"`
	RiskLevel     string        `json:"risk_level"`
	Warnings      []string      `json:"warnings,omitempty"`
}
