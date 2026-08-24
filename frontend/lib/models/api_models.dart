enum RiskSeverity { critical, high, medium, low, info, needsReview, unknown }

RiskSeverity riskSeverityFromJson(String? value) => switch (value) {
  'critical' => RiskSeverity.critical,
  'high' => RiskSeverity.high,
  'medium' => RiskSeverity.medium,
  'low' => RiskSeverity.low,
  'info' => RiskSeverity.info,
  'needs_review' => RiskSeverity.needsReview,
  _ => RiskSeverity.unknown,
};

class Pagination {
  const Pagination({
    required this.page,
    required this.pageSize,
    required this.total,
    required this.hasMore,
  });

  final int page;
  final int pageSize;
  final int total;
  final bool hasMore;

  factory Pagination.fromJson(Map<String, dynamic>? json) => Pagination(
    page: _integer(json?['page'], 1),
    pageSize: _integer(json?['page_size'], 50),
    total: _integer(json?['total']),
    hasMore: json?['has_more'] == true,
  );
}

class PagedResult<T> {
  const PagedResult(this.items, this.pagination, {this.scanId = ''});
  final List<T> items;
  final Pagination pagination;
  final String scanId;
}

class BackendVersion {
  const BackendVersion({required this.version, required this.schemaVersion});

  final String version;
  final String schemaVersion;

  factory BackendVersion.fromJson(Map<String, dynamic> json) => BackendVersion(
    version: _string(json['version'], 'unknown'),
    schemaVersion: _string(
      json['api_schema_version'] ?? json['schema_version'],
      'unknown',
    ),
  );
}

class ScanSummary {
  const ScanSummary({
    required this.id,
    required this.status,
    required this.platform,
    required this.startedAt,
    required this.completedAt,
    required this.certificateCount,
    required this.findingCount,
    required this.riskScore,
    required this.riskLevel,
  });

  final String id;
  final String status;
  final String platform;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int certificateCount;
  final int findingCount;
  final int riskScore;
  final RiskSeverity riskLevel;

  factory ScanSummary.fromJson(Map<String, dynamic> json) => ScanSummary(
    id: _string(json['id']),
    status: _string(json['status'], 'completed'),
    platform: _string(json['platform'], 'unknown'),
    startedAt: _date(json['started_at']),
    completedAt: _date(json['completed_at']),
    certificateCount: _integer(
      json['certificate_count'] ??
          (json['certificates'] is List
              ? (json['certificates'] as List).length
              : 0),
    ),
    findingCount: _integer(
      json['finding_count'] ??
          (json['findings'] is List ? (json['findings'] as List).length : 0),
    ),
    riskScore: _integer(json['risk_score']),
    riskLevel: riskSeverityFromJson(json['risk_level'] as String?),
  );
}

class CertificateLocation {
  const CertificateLocation({
    required this.platform,
    required this.store,
    required this.scope,
    required this.sourceType,
    required this.source,
    required this.trustStatus,
    required this.distrusted,
  });

  final String platform;
  final String store;
  final String scope;
  final String sourceType;
  final String source;
  final String trustStatus;
  final bool distrusted;

  factory CertificateLocation.fromJson(Map<String, dynamic> json) =>
      CertificateLocation(
        platform: _string(json['platform']),
        store: _string(json['store']),
        scope: _string(json['scope']),
        sourceType: _string(json['source_type']),
        source: _string(json['source']),
        trustStatus: _string(json['trust_status'], 'unknown'),
        distrusted: json['distrusted'] == true,
      );

  Map<String, dynamic> toJson() => {
    'platform': platform,
    'store': store,
    'scope': scope,
    'source_type': sourceType,
    'source': source,
    'trust_status': trustStatus,
    'distrusted': distrusted,
  };
}

class CertificateRecord {
  const CertificateRecord({
    required this.sha256,
    required this.sha1,
    required this.subject,
    required this.issuer,
    required this.serialNumber,
    required this.subjectKeyId,
    required this.authorityKeyId,
    required this.notBefore,
    required this.notAfter,
    required this.signatureAlgorithm,
    required this.publicKeyAlgorithm,
    required this.keyBits,
    required this.curve,
    required this.basicConstraintsValid,
    required this.isCa,
    required this.keyUsage,
    required this.extendedKeyUsage,
    required this.dnsNames,
    required this.ipAddresses,
    required this.emailAddresses,
    required this.uris,
    required this.selfSigned,
    required this.locations,
    required this.collectedAt,
    required this.firstSeen,
    required this.lastSeen,
    required this.baselineStatus,
    required this.baselineId,
    required this.warnings,
    required this.parseError,
  });

  final String sha256;
  final String sha1;
  final String subject;
  final String issuer;
  final String serialNumber;
  final String subjectKeyId;
  final String authorityKeyId;
  final DateTime? notBefore;
  final DateTime? notAfter;
  final String signatureAlgorithm;
  final String publicKeyAlgorithm;
  final int keyBits;
  final String curve;
  final bool basicConstraintsValid;
  final bool isCa;
  final List<String> keyUsage;
  final List<String> extendedKeyUsage;
  final List<String> dnsNames;
  final List<String> ipAddresses;
  final List<String> emailAddresses;
  final List<String> uris;
  final bool selfSigned;
  final List<CertificateLocation> locations;
  final DateTime? collectedAt;
  final DateTime? firstSeen;
  final DateTime? lastSeen;
  final String baselineStatus;
  final String baselineId;
  final List<String> warnings;
  final String parseError;

  int? daysRemaining([DateTime? now]) {
    final expires = notAfter;
    if (expires == null) return null;
    return expires.difference((now ?? DateTime.now()).toUtc()).inDays;
  }

  factory CertificateRecord.fromJson(Map<String, dynamic> json) =>
      CertificateRecord(
        sha256: _string(json['sha256']),
        sha1: _string(json['sha1']),
        subject: _string(json['subject']),
        issuer: _string(json['issuer']),
        serialNumber: _string(json['serial_number']),
        subjectKeyId: _string(json['subject_key_id']),
        authorityKeyId: _string(json['authority_key_id']),
        notBefore: _date(json['not_before']),
        notAfter: _date(json['not_after']),
        signatureAlgorithm: _string(json['signature_algorithm']),
        publicKeyAlgorithm: _string(json['public_key_algorithm']),
        keyBits: _integer(json['key_bits']),
        curve: _string(json['curve']),
        basicConstraintsValid: json['basic_constraints_valid'] == true,
        isCa: json['is_ca'] == true,
        keyUsage: _strings(json['key_usage']),
        extendedKeyUsage: _strings(json['extended_key_usage']),
        dnsNames: _strings(json['dns_names']),
        ipAddresses: _strings(json['ip_addresses']),
        emailAddresses: _strings(json['email_addresses']),
        uris: _strings(json['uris']),
        selfSigned: json['self_signed'] == true,
        locations: _maps(json['locations'])
            .map(CertificateLocation.fromJson)
            .toList(growable: false),
        collectedAt: _date(json['collected_at']),
        firstSeen: _date(json['first_seen']),
        lastSeen: _date(json['last_seen']),
        baselineStatus: _string(json['baseline_status']),
        baselineId: _string(json['baseline_id']),
        warnings: _strings(json['warnings']),
        parseError: _string(json['parse_error']),
      );

  Map<String, dynamic> toJson() => {
    'sha256': sha256,
    'sha1': sha1,
    'subject': subject,
    'issuer': issuer,
    'serial_number': serialNumber,
    'subject_key_id': subjectKeyId,
    'authority_key_id': authorityKeyId,
    'not_before': notBefore?.toIso8601String(),
    'not_after': notAfter?.toIso8601String(),
    'signature_algorithm': signatureAlgorithm,
    'public_key_algorithm': publicKeyAlgorithm,
    'key_bits': keyBits,
    'curve': curve,
    'basic_constraints_valid': basicConstraintsValid,
    'is_ca': isCa,
    'key_usage': keyUsage,
    'extended_key_usage': extendedKeyUsage,
    'dns_names': dnsNames,
    'ip_addresses': ipAddresses,
    'email_addresses': emailAddresses,
    'uris': uris,
    'self_signed': selfSigned,
    'locations': locations.map((item) => item.toJson()).toList(),
    'collected_at': collectedAt?.toIso8601String(),
    'first_seen': firstSeen?.toIso8601String(),
    'last_seen': lastSeen?.toIso8601String(),
    'baseline_status': baselineStatus,
    'baseline_id': baselineId,
    'warnings': warnings,
    'parse_error': parseError,
  };
}

class FindingRecord {
  const FindingRecord({
    required this.ruleId,
    required this.title,
    required this.severity,
    required this.confidence,
    required this.fact,
    required this.risk,
    required this.evidence,
    required this.fingerprint,
    required this.locations,
    required this.review,
  });

  final String ruleId;
  final String title;
  final RiskSeverity severity;
  final String confidence;
  final String fact;
  final String risk;
  final Map<String, dynamic> evidence;
  final String fingerprint;
  final List<CertificateLocation> locations;
  final String review;

  factory FindingRecord.fromJson(Map<String, dynamic> json) => FindingRecord(
    ruleId: _string(json['rule_id']),
    title: _string(json['title']),
    severity: riskSeverityFromJson(json['severity'] as String?),
    confidence: _string(json['confidence']),
    fact: _string(json['fact']),
    risk: _string(json['risk']),
    evidence: json['evidence'] is Map<String, dynamic>
        ? json['evidence'] as Map<String, dynamic>
        : const {},
    fingerprint: _string(json['fingerprint']),
    locations: _maps(json['locations'])
        .map(CertificateLocation.fromJson)
        .toList(growable: false),
    review: _string(json['review']),
  );
}

class BaselineSummary {
  const BaselineSummary({
    required this.id,
    required this.createdAt,
    required this.entryCount,
    required this.digest,
  });

  final String id;
  final DateTime? createdAt;
  final int entryCount;
  final String digest;

  factory BaselineSummary.fromJson(Map<String, dynamic> json) =>
      BaselineSummary(
        id: _string(json['id']),
        createdAt: _date(json['created_at']),
        entryCount: _integer(json['entry_count']),
        digest: _string(json['digest']),
      );
}

class BaselineChange {
  const BaselineChange({
    required this.type,
    required this.fingerprint,
    required this.detail,
  });
  final String type;
  final String fingerprint;
  final String detail;

  factory BaselineChange.fromJson(Map<String, dynamic> json) => BaselineChange(
    type: _string(json['type']),
    fingerprint: _string(json['fingerprint']),
    detail: _string(json['detail']),
  );
}

class DashboardData {
  const DashboardData({
    required this.hasData,
    required this.latestScan,
    required this.certificateCount,
    required this.installationCount,
    required this.certificateTypes,
    required this.severityCounts,
    required this.validityCounts,
    required this.storeDistribution,
    required this.signatureAlgorithms,
    required this.publicKeyAlgorithms,
    required this.recentChanges,
    required this.recentScans,
  });

  final bool hasData;
  final ScanSummary? latestScan;
  final int certificateCount;
  final int installationCount;
  final Map<String, int> certificateTypes;
  final Map<String, int> severityCounts;
  final Map<String, int> validityCounts;
  final Map<String, int> storeDistribution;
  final Map<String, int> signatureAlgorithms;
  final Map<String, int> publicKeyAlgorithms;
  final List<BaselineChange> recentChanges;
  final List<ScanSummary> recentScans;

  factory DashboardData.fromJson(Map<String, dynamic> json) => DashboardData(
    hasData: json['has_data'] == true,
    latestScan: json['latest_scan'] is Map<String, dynamic>
        ? ScanSummary.fromJson(json['latest_scan'] as Map<String, dynamic>)
        : null,
    certificateCount: _integer(json['certificate_count']),
    installationCount: _integer(json['installation_count']),
    certificateTypes: _intMap(json['certificate_types']),
    severityCounts: _intMap(json['severity_counts']),
    validityCounts: _intMap(json['validity_counts']),
    storeDistribution: _intMap(json['store_distribution']),
    signatureAlgorithms: _intMap(json['signature_algorithms']),
    publicKeyAlgorithms: _intMap(json['public_key_algorithms']),
    recentChanges: _maps(json['recent_changes'])
        .map(BaselineChange.fromJson)
        .toList(growable: false),
    recentScans: _maps(json['recent_scans'])
        .map(ScanSummary.fromJson)
        .toList(growable: false),
  );
}

class ScanJob {
  const ScanJob({
    required this.id,
    required this.status,
    required this.scanId,
    required this.error,
  });
  final String id;
  final String status;
  final String scanId;
  final String error;

  bool get finished => status == 'completed' || status == 'failed';

  factory ScanJob.fromJson(Map<String, dynamic> json) => ScanJob(
    id: _string(json['id']),
    status: _string(json['status']),
    scanId: _string(json['scan_id']),
    error: _string(json['error']),
  );
}

int _integer(dynamic value, [int fallback = 0]) => switch (value) {
  int number => number,
  num number => number.toInt(),
  String text => int.tryParse(text) ?? fallback,
  _ => fallback,
};

String _string(dynamic value, [String fallback = '']) =>
    value is String ? value : fallback;

DateTime? _date(dynamic value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

List<String> _strings(dynamic value) => value is List
    ? value.whereType<String>().toList(growable: false)
    : const [];

List<Map<String, dynamic>> _maps(dynamic value) => value is List
    ? value.whereType<Map<String, dynamic>>().toList(growable: false)
    : const [];

Map<String, int> _intMap(dynamic value) {
  if (value is! Map<String, dynamic>) return const {};
  return value.map((key, item) => MapEntry(key, _integer(item)));
}
