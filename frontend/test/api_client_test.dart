import 'dart:convert';

import 'package:certstore_sentry/api/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  CertStoreApiClient client(MockClient mock, {Duration? timeout}) =>
      CertStoreApiClient(
        baseUrl: 'http://api.example.test',
        token: 'top-secret-token',
        timeout: timeout ?? const Duration(seconds: 1),
        httpClient: mock,
      );

  test('loads version and paginated resources with bearer auth', () async {
    final mock = MockClient((request) async {
      expect(request.headers['authorization'], 'Bearer top-secret-token');
      if (request.url.path.endsWith('/version')) {
        return jsonResponse({
          'schema_version': '1.0',
          'api_schema_version': '1.0',
          'version': 'test',
        });
      }
      if (request.url.path.endsWith('/scans')) {
        return jsonResponse({
          'schema_version': '1.0',
          'scans': [
            {
              'id': 'scan1',
              'status': 'completed',
              'platform': 'linux',
              'certificate_count': 1,
            },
          ],
          'pagination': {
            'page': 1,
            'page_size': 25,
            'total': 1,
            'has_more': false,
          },
        });
      }
      return jsonResponse({
        'schema_version': '1.0',
        'scan_id': 'scan1',
        'certificates': [certificateJson()],
        'pagination': {
          'page': 1,
          'page_size': 50,
          'total': 1,
          'has_more': false,
        },
      });
    });
    final api = client(mock);
    expect((await api.version()).version, 'test');
    expect((await api.scans()).items.single.id, 'scan1');
    expect((await api.certificates()).items.single.subject, 'CN=Test');
    api.close();
  });

  test('encodes certificate and finding filter contracts', () async {
    var requests = 0;
    final api = client(
      MockClient((request) async {
        requests++;
        if (request.url.path.endsWith('/certificates')) {
          expect(request.url.queryParameters['platform'], 'linux');
          expect(request.url.queryParameters['store'], 'system');
          expect(request.url.queryParameters['scope'], 'machine');
          expect(request.url.queryParameters['algorithm'], 'rsa');
          expect(request.url.queryParameters['view'], 'installation');
          return jsonResponse({
            'schema_version': '1.0',
            'certificates': <Object>[],
            'pagination': <String, Object>{'total': 0},
          });
        }
        expect(request.url.queryParameters['scan_id'], 'scan1');
        expect(request.url.queryParameters['platform'], 'linux');
        return jsonResponse({
          'schema_version': '1.0',
          'findings': <Object>[],
          'pagination': <String, Object>{'total': 0},
        });
      }),
    );
    await api.certificates(
      platform: 'linux',
      store: 'system',
      scope: 'machine',
      algorithm: 'rsa',
      view: 'installation',
    );
    await api.findings(scanId: 'scan1', platform: 'linux');
    expect(requests, 2);
    api.close();
  });

  for (final item in <(int, String)>[
    (401, 'unauthorized'),
    (403, 'origin_not_allowed'),
    (404, 'not_found'),
    (409, 'scan_in_progress'),
    (500, 'storage_error'),
  ]) {
    test('maps HTTP ${item.$1} errors', () async {
      final api = client(
        MockClient(
          (_) async => jsonResponse({
            'schema_version': '1.0',
            'error': {'code': item.$2, 'message': 'failure top-secret-token'},
          }, status: item.$1),
        ),
      );
      await expectLater(
        api.version(),
        throwsA(
          isA<ApiException>()
              .having((error) => error.statusCode, 'status', item.$1)
              .having((error) => error.code, 'code', item.$2)
              .having(
                (error) => error.message.contains('top-secret-token'),
                'redacted',
                isFalse,
              ),
        ),
      );
    });
  }

  test('maps invalid JSON and request timeout', () async {
    final invalid = client(
      MockClient((_) async => http.Response('<html>', 200)),
    );
    await expectLater(
      invalid.version(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.code,
          'code',
          'invalid_json',
        ),
      ),
    );

    final slow = client(
      MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 40));
        return jsonResponse({});
      }),
      timeout: const Duration(milliseconds: 2),
    );
    await expectLater(
      slow.version(),
      throwsA(
        isA<ApiException>().having((error) => error.code, 'code', 'timeout'),
      ),
    );
  });

  test('detects schema compatibility by stable major version', () {
    expect(isSchemaCompatible('1.9'), isTrue);
    expect(isSchemaCompatible('2.0'), isFalse);
  });

  test('starts an async scan and polls until completion', () async {
    var polls = 0;
    final api = client(
      MockClient((request) async {
        if (request.method == 'POST') {
          expect(request.headers['prefer'], 'respond-async');
          return jsonResponse({
            'schema_version': '1.0',
            'job': {'id': 'job1', 'status': 'running'},
          }, status: 202);
        }
        polls++;
        return jsonResponse({
          'schema_version': '1.0',
          'job': {
            'id': 'job1',
            'status': polls > 1 ? 'completed' : 'running',
            'scan_id': polls > 1 ? 'scan1' : '',
          },
        });
      }),
    );
    final finished = await api.waitForScan(
      await api.startScan(),
      interval: Duration.zero,
      maxPolls: 3,
    );
    expect(finished.scanId, 'scan1');
    expect(polls, 2);
  });
}

http.Response jsonResponse(Map<String, dynamic> body, {int status = 200}) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> certificateJson() => {
  'sha256': List.filled(64, 'a').join(),
  'sha1': List.filled(40, 'b').join(),
  'subject': 'CN=Test',
  'issuer': 'CN=Issuer',
  'serial_number': '1',
  'not_before': '2026-01-01T00:00:00Z',
  'not_after': '2027-01-01T00:00:00Z',
  'signature_algorithm': 'SHA256-RSA',
  'public_key_algorithm': 'RSA',
  'key_bits': 2048,
  'locations': <Map<String, dynamic>>[],
};
