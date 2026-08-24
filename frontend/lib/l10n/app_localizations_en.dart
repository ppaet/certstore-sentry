// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'CertStoreSentry';

  @override
  String get connectTitle => 'Connect to CertStoreSentry';

  @override
  String get connectSubtitle =>
      'The client reads certificate inventory and findings from a Go API. It never accesses private keys.';

  @override
  String get apiBaseUrl => 'API base URL';

  @override
  String get token => 'Bearer token (optional for loopback)';

  @override
  String get tokenHint => 'Tokens are redacted from errors and logs.';

  @override
  String get timeout => 'Request timeout (seconds)';

  @override
  String get testConnection => 'Test connection';

  @override
  String get save => 'Save';

  @override
  String get connectionSuccess => 'Connected to the backend';

  @override
  String get connectionFailure => 'Could not connect';

  @override
  String get localConnection => 'Local loopback connection';

  @override
  String get remoteConnection => 'Remote connection';

  @override
  String get insecureRemoteWarning =>
      'Remote HTTP is not encrypted. Use HTTPS through a trusted reverse proxy.';

  @override
  String get schemaIncompatible =>
      'The backend API schema is not compatible with this client.';

  @override
  String get dashboard => 'Dashboard';

  @override
  String get scans => 'Scans';

  @override
  String get certificates => 'Certificates';

  @override
  String get findings => 'Findings';

  @override
  String get baselines => 'Baselines';

  @override
  String get settings => 'Settings';

  @override
  String get about => 'About & diagnostics';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading…';

  @override
  String get offline =>
      'The backend is unavailable. Check the connection and retry.';

  @override
  String get noData => 'No data yet';

  @override
  String get noScans => 'No scans have been saved.';

  @override
  String get noCertificates => 'No certificates match the current filters.';

  @override
  String get noFindings =>
      'No findings match the current filters. This does not prove the system is absolutely safe.';

  @override
  String get noBaselines => 'No approved-state baselines have been created.';

  @override
  String get startScan => 'Start scan';

  @override
  String get scanStarted => 'Scan started';

  @override
  String get scanInProgress => 'A scan is already in progress.';

  @override
  String get status => 'Status';

  @override
  String get platform => 'Platform';

  @override
  String get startedAt => 'Started';

  @override
  String get completedAt => 'Completed';

  @override
  String get certificateCount => 'Certificates';

  @override
  String get installationCount => 'Installations';

  @override
  String get rootCa => 'Root CAs';

  @override
  String get intermediateCa => 'Intermediate CAs';

  @override
  String get endEntity => 'End-entity';

  @override
  String get critical => 'Critical';

  @override
  String get high => 'High';

  @override
  String get medium => 'Medium';

  @override
  String get low => 'Low';

  @override
  String get info => 'Info';

  @override
  String get expired => 'Expired';

  @override
  String get expiring30 => 'Expires in 30 days';

  @override
  String get expiring60 => 'Expires in 31–60 days';

  @override
  String get expiring90 => 'Expires in 61–90 days';

  @override
  String get notYetValid => 'Not yet valid';

  @override
  String get recentScans => 'Recent scans';

  @override
  String get recentChanges => 'Recent certificate changes';

  @override
  String get storeDistribution => 'Store and scope distribution';

  @override
  String get signatureAlgorithms => 'Signature algorithms';

  @override
  String get publicKeyAlgorithms => 'Public-key algorithms';

  @override
  String get search => 'Search';

  @override
  String get filter => 'Filter';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get subject => 'Subject';

  @override
  String get issuer => 'Issuer';

  @override
  String get serial => 'Serial number';

  @override
  String get sha256 => 'SHA-256 fingerprint';

  @override
  String get sha1 => 'SHA-1 fingerprint';

  @override
  String get validFrom => 'Valid from';

  @override
  String get validUntil => 'Valid until';

  @override
  String get remainingDays => 'Remaining days';

  @override
  String get algorithm => 'Algorithm';

  @override
  String get key => 'Public key';

  @override
  String get basicConstraints => 'Basic Constraints';

  @override
  String get keyUsage => 'Key Usage';

  @override
  String get extendedKeyUsage => 'Extended Key Usage';

  @override
  String get san => 'Subject Alternative Names';

  @override
  String get selfSigned => 'Self-signed';

  @override
  String get ca => 'Certificate authority';

  @override
  String get trustStatus => 'Native trust status';

  @override
  String get locations => 'Installation locations';

  @override
  String get firstSeen => 'First observed';

  @override
  String get lastSeen => 'Last observed';

  @override
  String get relatedFindings => 'Related findings';

  @override
  String get baselineStatus => 'Baseline status';

  @override
  String get copy => 'Copy';

  @override
  String get copied => 'Copied';

  @override
  String get details => 'Details';

  @override
  String get rule => 'Rule';

  @override
  String get fact => 'Observed fact';

  @override
  String get evidence => 'Evidence';

  @override
  String get riskExplanation => 'Risk explanation';

  @override
  String get manualReview => 'Manual review guidance';

  @override
  String get needsReviewNote =>
      'needs_review is a review state, not a malicious verdict.';

  @override
  String get createBaseline => 'Create baseline';

  @override
  String get baselineName => 'Baseline name';

  @override
  String get diff => 'Compare';

  @override
  String get verify => 'Verify';

  @override
  String get verified => 'Digest verified';

  @override
  String get baselineExplanation =>
      'A baseline records an approved state at one point in time; it is not a public-CA truth list.';

  @override
  String get confirm => 'Confirm';

  @override
  String get cancel => 'Cancel';

  @override
  String get theme => 'Theme';

  @override
  String get systemTheme => 'Follow system';

  @override
  String get lightTheme => 'Light';

  @override
  String get darkTheme => 'Dark';

  @override
  String get language => 'Language';

  @override
  String get chinese => '简体中文';

  @override
  String get english => 'English';

  @override
  String get clearCache => 'Clear local cache';

  @override
  String get cacheCleared => 'Local cache cleared';

  @override
  String get backendVersion => 'Backend version';

  @override
  String get frontendVersion => 'Frontend version';

  @override
  String get schemaVersion => 'API schema version';

  @override
  String get privacy => 'Privacy';

  @override
  String get noPrivateKeys =>
      'This client never requests, reads, or stores certificate private keys. Public PEM is not requested by default.';

  @override
  String get docs => 'Documentation';

  @override
  String get license => 'Open-source license';

  @override
  String get diagnostics => 'Connection diagnostics';

  @override
  String get testAgain => 'Run diagnostics';

  @override
  String get responseTime => 'Response time';

  @override
  String get connectionType => 'Connection type';

  @override
  String get local => 'Local';

  @override
  String get remote => 'Remote';

  @override
  String get insecure => 'Unencrypted';

  @override
  String get secure => 'Encrypted';

  @override
  String get endpoint => 'Endpoint';

  @override
  String get exportJson => 'Export loaded JSON';

  @override
  String get exportCsv => 'Export loaded CSV';

  @override
  String get exportScopeLoaded =>
      'Exports include only the records currently loaded in the client.';

  @override
  String get page => 'Page';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get rowsPerPage => 'Rows per page';

  @override
  String get sort => 'Sort';

  @override
  String get all => 'All';

  @override
  String get yes => 'Yes';

  @override
  String get no => 'No';

  @override
  String get unknown => 'Unknown';

  @override
  String get openDocumentation => 'Open documentation';

  @override
  String get scanFailed => 'Scan failed';

  @override
  String get compareScans => 'Compare scans';

  @override
  String get fromScan => 'From scan';

  @override
  String get toScan => 'To scan';

  @override
  String get added => 'Added';

  @override
  String get removed => 'Removed';

  @override
  String get changed => 'Location or trust changed';

  @override
  String get riskScore => 'Risk score';

  @override
  String get ascending => 'Ascending';

  @override
  String get descending => 'Descending';

  @override
  String get approved => 'Approved';

  @override
  String get notInLatestBaseline => 'Not in latest baseline';

  @override
  String get notEvaluated => 'Not evaluated';

  @override
  String get store => 'Store';

  @override
  String get scope => 'Scope';

  @override
  String get incompatibleSchema =>
      'The backend API schema is not compatible with this client.';
}
