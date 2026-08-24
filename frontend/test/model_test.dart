import 'dart:convert';
import 'dart:io';

import 'package:certstore_sentry/models/api_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('certificate JSON parsing preserves API fields and UTC dates', () {
    final cert = CertificateRecord.fromJson({
      'sha256': List.filled(64, 'a').join(),
      'sha1': List.filled(40, 'b').join(),
      'subject': 'CN=Leaf',
      'issuer': 'CN=Issuer',
      'serial_number': '01',
      'not_before': '2026-01-01T00:00:00Z',
      'not_after': '2026-01-31T00:00:00Z',
      'first_seen': '2026-01-01T00:00:00Z',
      'last_seen': '2026-01-02T00:00:00Z',
      'baseline_status': 'approved',
      'baseline_id': 'approved-1',
      'signature_algorithm': 'SHA256-RSA',
      'public_key_algorithm': 'RSA',
      'key_bits': 2048,
      'is_ca': false,
      'locations': [
        {
          'platform': 'linux',
          'store': 'system',
          'scope': 'machine',
          'trust_status': 'trusted',
        },
      ],
    });
    expect(cert.subject, 'CN=Leaf');
    expect(cert.notAfter!.isUtc, isTrue);
    expect(cert.locations.single.trustStatus, 'trusted');
    expect(cert.daysRemaining(DateTime.utc(2026, 1, 1)), 30);
    expect(cert.firstSeen!.isUtc, isTrue);
    expect(cert.lastSeen!.isUtc, isTrue);
    expect(cert.baselineStatus, 'approved');
    expect(cert.baselineId, 'approved-1');
    expect(cert.toJson()['sha256'], List.filled(64, 'a').join());
  });

  test('pagination and risk mappings handle stable enums', () {
    final page = Pagination.fromJson({
      'page': 2,
      'page_size': 25,
      'total': 51,
      'has_more': true,
    });
    expect(
      (page.page, page.pageSize, page.total, page.hasMore),
      (2, 25, 51, true),
    );
    expect(riskSeverityFromJson('critical'), RiskSeverity.critical);
    expect(riskSeverityFromJson('needs_review'), RiskSeverity.needsReview);
    expect(riskSeverityFromJson('new_value'), RiskSeverity.unknown);
  });

  test('English and Chinese ARB files have identical message keys', () {
    Map<String, dynamic> read(String name) =>
        jsonDecode(File('lib/l10n/$name').readAsStringSync())
            as Map<String, dynamic>;
    final en = read('app_en.arb').keys
        .where((key) => !key.startsWith('@'))
        .toSet();
    final zh = read('app_zh.arb').keys
        .where((key) => !key.startsWith('@'))
        .toSet();
    expect(zh.difference(en), isEmpty);
    expect(en.difference(zh), isEmpty);
    expect(en.length, greaterThan(80));
  });
}
