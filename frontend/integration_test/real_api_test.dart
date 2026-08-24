import 'package:certstore_sentry/api/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const baseUrl = String.fromEnvironment('CERTSTORE_SENTRY_E2E_URL');

  testWidgets(
    'real Go API contract covers dashboard certificates findings and baselines',
    (tester) async {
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
      final certificates = await api.certificates(pageSize: 5);
      expect(certificates.items, isNotEmpty);
      final detail = await api.certificate(certificates.items.first.sha256);
      expect(detail.sha256, certificates.items.first.sha256);
      final findings = await api.findings(pageSize: 5);
      expect(findings.pagination.total, greaterThanOrEqualTo(0));
      final baselines = await api.baselines();
      expect(baselines, isA<List>());
    },
    skip: baseUrl.isEmpty,
  );
}
