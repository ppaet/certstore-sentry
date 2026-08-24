import 'dart:async';
import 'dart:convert';

import 'package:certstore_sentry/api/api_client.dart';
import 'package:certstore_sentry/app/app.dart';
import 'package:certstore_sentry/core/providers.dart';
import 'package:certstore_sentry/core/settings_repository.dart';
import 'package:certstore_sentry/features/certificates/certificate_detail_page.dart';
import 'package:certstore_sentry/features/findings/findings_page.dart';
import 'package:certstore_sentry/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final testCase in <(double, Type, String)>[
    (390, NavigationBar, '概览'),
    (800, NavigationRail, '概览'),
    (1400, ListTile, '概览'),
  ]) {
    testWidgets('Chinese Dashboard adapts at ${testCase.$1}px', (tester) async {
      setViewport(tester, testCase.$1, 900);
      await tester.pumpWidget(testApp(locale: const Locale('zh')));
      await tester.pumpAndSettle();
      expect(find.byType(testCase.$2), findsWidgets);
      expect(find.text(testCase.$3), findsWidgets);
      expect(find.text('证书数'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('English Dashboard renders in dark mode at 200% text scale', (
    tester,
  ) async {
    setViewport(tester, 390, 1000, textScale: 2);
    await tester.pumpWidget(
      testApp(locale: const Locale('en'), theme: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dashboard'), findsWidgets);
    expect(find.text('Certificates'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dashboard has loading, empty, and API error states', (
    tester,
  ) async {
    setViewport(tester, 800, 800);
    final completer = Completer<http.Response>();
    await tester.pumpWidget(
      testApp(
        mock: MockClient((request) {
          if (request.url.path.endsWith('/dashboard')) return completer.future;
          return Future.value(response(versionJson));
        }),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);

    completer.complete(response({'schema_version': '1.0', 'has_data': false}));
    await tester.pumpAndSettle();
    expect(find.text('暂无数据'), findsOneWidget);

    await tester.pumpWidget(
      testApp(
        mock: MockClient(
          (_) async => response({
            'schema_version': '1.0',
            'error': {
              'code': 'storage_error',
              'message': 'database unavailable',
            },
          }, status: 500),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('后端不可用'), findsOneWidget);
  });

  testWidgets('certificate list submits filters to real API query model', (
    tester,
  ) async {
    setViewport(tester, 800, 900);
    Uri? certificateUri;
    final mock = MockClient((request) async {
      if (request.url.path == '/api/v1/certificates') {
        certificateUri = request.url;
        return response(pageJson('certificates', [certificateJson()]));
      }
      if (request.url.path.endsWith('/dashboard')) {
        return response(dashboardJson);
      }
      return response(versionJson);
    });
    await tester.pumpWidget(testApp(mock: mock));
    await tester.pumpAndSettle();
    await tester.tap(find.text('证书').first);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('certificate-search')),
      'Issuer',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(certificateUri?.queryParameters['q'], 'Issuer');
    expect(find.textContaining('CN=Test'), findsWidgets);
  });

  testWidgets('certificate detail exposes fingerprints and installation data', (
    tester,
  ) async {
    setViewport(tester, 1000, 900);
    final api = apiWith(
      MockClient((request) async {
        if (request.url.path.startsWith('/api/v1/findings')) {
          return response(pageJson('findings', [findingJson()]));
        }
        return response(certificateJson());
      }),
    );
    await tester.pumpWidget(
      localizedHome(
        CertificateDetailPage(fingerprint: List.filled(64, 'a').join()),
        api,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('SHA-256 指纹'), findsOneWidget);
    expect(find.textContaining('machine/system'), findsOneWidget);
    expect(find.textContaining('CSS001'), findsOneWidget);
  });

  testWidgets('finding detail expands fact, risk, evidence, and review', (
    tester,
  ) async {
    setViewport(tester, 900, 900);
    final api = apiWith(
      MockClient((_) async => response(pageJson('findings', [findingJson()]))),
    );
    await tester.pumpWidget(localizedHome(const FindingsPage(), api));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CSS001 · Expired certificate'));
    await tester.pumpAndSettle();
    expect(find.text('风险说明'), findsOneWidget);
    expect(find.text('人工核查建议'), findsOneWidget);
    expect(find.textContaining('Confirm ownership'), findsOneWidget);
  });
}

Widget testApp({
  Locale locale = const Locale('zh'),
  ThemeMode theme = ThemeMode.light,
  MockClient? mock,
}) {
  final settings = ClientSettings.defaults().copyWith(
    configured: true,
    locale: locale,
    themeMode: theme,
  );
  final api = apiWith(mock ?? MockClient(defaultHandler));
  return ProviderScope(
    overrides: [
      settingsStoreProvider.overrideWithValue(MemorySettingsStore(settings)),
      apiClientProvider.overrideWithValue(api),
    ],
    child: const CertStoreSentryApp(),
  );
}

Widget localizedHome(Widget child, CertStoreApiClient api) => ProviderScope(
  overrides: [apiClientProvider.overrideWithValue(api)],
  child: MaterialApp(
    locale: const Locale('zh'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  ),
);

CertStoreApiClient apiWith(MockClient client) => CertStoreApiClient(
  baseUrl: 'http://127.0.0.1:8787',
  token: '',
  timeout: const Duration(seconds: 1),
  httpClient: client,
);

Future<http.Response> defaultHandler(http.Request request) async {
  if (request.url.path.endsWith('/dashboard')) return response(dashboardJson);
  return response(versionJson);
}

void setViewport(
  WidgetTester tester,
  double width,
  double height, {
  double textScale = 1,
}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, height);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
    tester.platformDispatcher.clearTextScaleFactorTestValue();
  });
}

http.Response response(Map<String, dynamic> json, {int status = 200}) =>
    http.Response(
      jsonEncode(json),
      status,
      headers: {'content-type': 'application/json'},
    );

const versionJson = <String, dynamic>{
  'schema_version': '1.0',
  'api_schema_version': '1.0',
  'version': 'test',
};

final dashboardJson = <String, dynamic>{
  'schema_version': '1.0',
  'has_data': true,
  'latest_scan': {
    'id': 'scan1',
    'status': 'completed',
    'platform': 'linux',
    'completed_at': '2026-08-24T00:00:00Z',
    'certificate_count': 1,
    'finding_count': 1,
    'risk_level': 'medium',
  },
  'certificate_count': 1,
  'installation_count': 1,
  'certificate_types': {'root_ca': 1, 'intermediate_ca': 0, 'end_entity': 0},
  'severity_counts': {'medium': 1},
  'validity_counts': {'expiring_30': 1},
  'store_distribution': {'machine/system': 1},
  'signature_algorithms': {'SHA256-RSA': 1},
  'public_key_algorithms': {'RSA': 1},
  'recent_changes': <dynamic>[],
  'recent_scans': <dynamic>[],
};

Map<String, dynamic> pageJson(String key, List<Map<String, dynamic>> items) => {
  'schema_version': '1.0',
  key: items,
  'pagination': {
    'page': 1,
    'page_size': 50,
    'total': items.length,
    'has_more': false,
  },
};

Map<String, dynamic> certificateJson() => {
  'sha256': List.filled(64, 'a').join(),
  'sha1': List.filled(40, 'b').join(),
  'subject': 'CN=Test',
  'issuer': 'CN=Issuer',
  'serial_number': '01',
  'not_before': '2026-01-01T00:00:00Z',
  'not_after': '2027-01-01T00:00:00Z',
  'signature_algorithm': 'SHA256-RSA',
  'public_key_algorithm': 'RSA',
  'key_bits': 2048,
  'basic_constraints_valid': true,
  'is_ca': true,
  'self_signed': true,
  'locations': [
    {
      'platform': 'linux',
      'scope': 'machine',
      'store': 'system',
      'trust_status': 'trusted',
    },
  ],
};

Map<String, dynamic> findingJson() => {
  'rule_id': 'CSS001',
  'title': 'Expired certificate',
  'severity': 'medium',
  'confidence': 'high',
  'fact': 'Certificate expired',
  'risk': 'It may fail validation.',
  'evidence': {'not_after': '2026-01-01T00:00:00Z'},
  'fingerprint': List.filled(64, 'a').join(),
  'locations': <dynamic>[],
  'review': 'Confirm ownership and intent.',
};
