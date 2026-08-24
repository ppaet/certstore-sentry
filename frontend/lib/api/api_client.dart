// ignore_for_file: prefer_initializing_formals

import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/connection_security.dart';
import '../models/api_models.dart';

const supportedApiSchema = '1.0';

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.code = 'request_failed',
    this.statusCode,
    this.retryable = false,
  });

  final String message;
  final String code;
  final int? statusCode;
  final bool retryable;

  @override
  String toString() => message;
}

class CertStoreApiClient {
  CertStoreApiClient({
    required String baseUrl,
    required String token,
    required Duration timeout,
    http.Client? httpClient,
  }) : baseUrl = normalizedBaseUrl(baseUrl),
       _token = token,
       _timeout = timeout,
       _http = httpClient ?? http.Client();

  final String baseUrl;
  final String _token;
  final Duration _timeout;
  final http.Client _http;

  void close() => _http.close();

  Future<BackendVersion> version() async =>
      BackendVersion.fromJson(await _get('/api/v1/version'));

  Future<DashboardData> dashboard() async =>
      DashboardData.fromJson(await _get('/api/v1/dashboard'));

  Future<PagedResult<ScanSummary>> scans({
    int page = 1,
    int pageSize = 25,
    String status = '',
  }) async {
    final json = await _get('/api/v1/scans', {
      'page': '$page',
      'page_size': '$pageSize',
      if (status.isNotEmpty) 'status': status,
    });
    return PagedResult(
      _maps(json['scans']).map(ScanSummary.fromJson).toList(growable: false),
      Pagination.fromJson(json['pagination'] as Map<String, dynamic>?),
    );
  }

  Future<PagedResult<CertificateRecord>> certificates({
    int page = 1,
    int pageSize = 50,
    String scanId = '',
    String query = '',
    String severity = '',
    String platform = '',
    String store = '',
    String scope = '',
    String caType = '',
    String validity = '',
    String algorithm = '',
    String sort = 'subject',
    String order = 'asc',
    String view = 'certificate',
  }) async {
    final json = await _get('/api/v1/certificates', {
      'page': '$page',
      'page_size': '$pageSize',
      'sort': sort,
      'order': order,
      'view': view,
      if (scanId.isNotEmpty) 'scan_id': scanId,
      if (query.isNotEmpty) 'q': query,
      if (severity.isNotEmpty) 'severity': severity,
      if (platform.isNotEmpty) 'platform': platform,
      if (store.isNotEmpty) 'store': store,
      if (scope.isNotEmpty) 'scope': scope,
      if (caType.isNotEmpty) 'ca_type': caType,
      if (validity.isNotEmpty) 'validity': validity,
      if (algorithm.isNotEmpty) 'algorithm': algorithm,
    });
    return PagedResult(
      _maps(json['certificates'])
          .map(CertificateRecord.fromJson)
          .toList(growable: false),
      Pagination.fromJson(json['pagination'] as Map<String, dynamic>?),
      scanId: json['scan_id'] as String? ?? '',
    );
  }

  Future<CertificateRecord> certificate(String fingerprint) async =>
      CertificateRecord.fromJson(
        await _get('/api/v1/certificates/$fingerprint'),
      );

  Future<PagedResult<FindingRecord>> findings({
    int page = 1,
    int pageSize = 50,
    String scanId = '',
    String query = '',
    String severity = '',
    String ruleId = '',
    String platform = '',
  }) async {
    final json = await _get('/api/v1/findings', {
      'page': '$page',
      'page_size': '$pageSize',
      if (scanId.isNotEmpty) 'scan_id': scanId,
      if (query.isNotEmpty) 'q': query,
      if (severity.isNotEmpty) 'severity': severity,
      if (ruleId.isNotEmpty) 'rule_id': ruleId,
      if (platform.isNotEmpty) 'platform': platform,
    });
    return PagedResult(
      _maps(json['findings'])
          .map(FindingRecord.fromJson)
          .toList(growable: false),
      Pagination.fromJson(json['pagination'] as Map<String, dynamic>?),
      scanId: json['scan_id'] as String? ?? '',
    );
  }

  Future<List<BaselineSummary>> baselines() async {
    final json = await _get('/api/v1/baselines');
    return _maps(json['baselines'])
        .map(BaselineSummary.fromJson)
        .toList(growable: false);
  }

  Future<void> createBaseline(String scanId, String id) async {
    await _post('/api/v1/baselines', {'scan_id': scanId, 'id': id});
  }

  Future<bool> verifyBaseline(String id) async {
    final json = await _get('/api/v1/baselines/${Uri.encodeComponent(id)}');
    return json['verified'] == true;
  }

  Future<List<BaselineChange>> baselineDiff(
    String baselineId,
    String scanId,
  ) async {
    final json = await _post(
      '/api/v1/baselines/${Uri.encodeComponent(baselineId)}/diff',
      {'scan_id': scanId},
    );
    return _maps(json['changes'])
        .map(BaselineChange.fromJson)
        .toList(growable: false);
  }

  Future<List<BaselineChange>> scanDiff(String from, String to) async {
    final json = await _get('/api/v1/diff', {'from_scan': from, 'to_scan': to});
    return _maps(json['changes'])
        .map(BaselineChange.fromJson)
        .toList(growable: false);
  }

  Future<ScanJob> startScan({String store = '', String scope = ''}) async {
    final json = await _post(
      '/api/v1/scans',
      {'store': store, 'scope': scope},
      extraHeaders: const {'Prefer': 'respond-async'},
    );
    return ScanJob.fromJson(json['job'] as Map<String, dynamic>);
  }

  Future<ScanJob> scanJob(String id) async {
    final json = await _get('/api/v1/scan-jobs/$id');
    return ScanJob.fromJson(json['job'] as Map<String, dynamic>);
  }

  Future<ScanJob> waitForScan(
    ScanJob initial, {
    Duration interval = const Duration(seconds: 1),
    int maxPolls = 600,
  }) async {
    var job = initial;
    for (var attempt = 0; !job.finished && attempt < maxPolls; attempt++) {
      await Future<void>.delayed(interval);
      job = await scanJob(job.id);
    }
    if (!job.finished) {
      throw const ApiException(
        message: 'Timed out waiting for the scan to finish.',
        code: 'scan_timeout',
        retryable: true,
      );
    }
    if (job.status == 'failed') {
      throw ApiException(message: job.error, code: 'scan_failed');
    }
    return job;
  }

  Future<Map<String, dynamic>> _get(
    String path, [
    Map<String, String>? query,
  ]) async {
    ApiException? lastError;
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        return await _request('GET', path, query: query);
      } on ApiException catch (error) {
        lastError = error;
        if (!error.retryable || attempt == 1) rethrow;
      }
    }
    throw lastError!;
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    Map<String, String> extraHeaders = const {},
  }) => _request('POST', path, body: body, extraHeaders: extraHeaders);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    Map<String, String> extraHeaders = const {},
  }) async {
    final uri = Uri.parse('$baseUrl$path').replace(queryParameters: query);
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (_token.isNotEmpty) 'Authorization': 'Bearer $_token',
      ...extraHeaders,
    };
    try {
      final request = http.Request(method, uri)
        ..headers.addAll(headers)
        ..body = body == null ? '' : jsonEncode(body);
      final streamed = await _http.send(request).timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      Map<String, dynamic> decoded;
      try {
        final value = jsonDecode(response.body);
        if (value is! Map<String, dynamic>) throw const FormatException();
        decoded = value;
      } on FormatException {
        throw ApiException(
          message: 'The backend returned invalid JSON.',
          code: 'invalid_json',
          statusCode: response.statusCode,
          retryable: response.statusCode >= 500,
        );
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = decoded['error'];
        final map = error is Map<String, dynamic> ? error : const {};
        throw ApiException(
          message: redactSecret(
            map['message'] as String? ?? 'Request failed.',
            _token,
          ),
          code: map['code'] as String? ?? 'http_error',
          statusCode: response.statusCode,
          retryable: response.statusCode >= 500 || response.statusCode == 429,
        );
      }
      return decoded;
    } on TimeoutException {
      throw const ApiException(
        message: 'The request timed out.',
        code: 'timeout',
        retryable: true,
      );
    } on ApiException {
      rethrow;
    } catch (error) {
      throw ApiException(
        message: redactSecret('Network error: $error', _token),
        code: 'network_error',
        retryable: true,
      );
    }
  }
}

bool isSchemaCompatible(String value) =>
    value.split('.').first == supportedApiSchema.split('.').first;

List<Map<String, dynamic>> _maps(dynamic value) => value is List
    ? value.whereType<Map<String, dynamic>>().toList(growable: false)
    : const [];
