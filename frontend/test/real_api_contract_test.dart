import 'package:certstore_sentry/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const baseUrl = String.fromEnvironment('CERTSTORE_SENTRY_E2E_URL');

  test(
    'Flutter client completes a real Go API scan-to-baseline contract',
    () async {
      final api = CertStoreApiClient(
        baseUrl: baseUrl,
        token: const String.fromEnvironment('CERTSTORE_SENTRY_E2E_TOKEN'),
        timeout: const Duration(seconds: 30),
      );
      addTearDown(api.close);

      final version = await api.version();
      expect(isSchemaCompatible(version.schemaVersion), isTrue);
      final dashboard = await api.dashboard();
      expect(dashboard.hasData, isTrue);
      expect(dashboard.certificateCount, greaterThan(0));

      final scans = await api.scans(pageSize: 5);
      expect(scans.items, isNotEmpty);
      final scanId = scans.items.first.id;
      final certificates = await api.certificates(scanId: scanId, pageSize: 5);
      final installations = await api.certificates(
        scanId: scanId,
        pageSize: 5,
        view: 'installation',
      );
      expect(certificates.items, isNotEmpty);
      expect(
        installations.pagination.total,
        greaterThanOrEqualTo(certificates.pagination.total),
      );

      final fingerprint = certificates.items.first.sha256;
      final detail = await api.certificate(fingerprint);
      expect(detail.sha256, fingerprint);
      expect(detail.firstSeen, isNotNull);
      expect(detail.lastSeen, isNotNull);

      final findings = await api.findings(scanId: scanId, pageSize: 5);
      expect(findings.pagination.total, greaterThanOrEqualTo(0));

      const baselineId = 'flutter-real-api-contract';
      await api.createBaseline(scanId, baselineId);
      expect(await api.verifyBaseline(baselineId), isTrue);
      expect(await api.baselineDiff(baselineId, scanId), isEmpty);
      final approved = await api.certificate(fingerprint);
      expect(approved.baselineStatus, 'approved');
      expect(approved.baselineId, baselineId);
    },
    skip: baseUrl.isEmpty,
  );
}
