import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../models/api_models.dart';
import 'settings_repository.dart';

final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsRepository(),
);

class SettingsState {
  const SettingsState({required this.loading, required this.settings});
  final bool loading;
  final ClientSettings settings;
}

class SettingsController extends StateNotifier<SettingsState> {
  SettingsController(this._store)
    : super(SettingsState(loading: true, settings: ClientSettings.defaults())) {
    _load();
  }

  final SettingsStore _store;

  Future<void> _load() async {
    final settings = await _store.load();
    if (mounted) state = SettingsState(loading: false, settings: settings);
  }

  Future<void> save(ClientSettings settings) async {
    await _store.save(settings);
    if (mounted) state = SettingsState(loading: false, settings: settings);
  }

  Future<void> setLocale(Locale locale) =>
      save(state.settings.copyWith(locale: locale));

  Future<void> setTheme(ThemeMode mode) =>
      save(state.settings.copyWith(themeMode: mode));

  Future<void> clear() async {
    await _store.clear();
    if (mounted) {
      state = SettingsState(
        loading: false,
        settings: ClientSettings.defaults(),
      );
    }
  }
}

final settingsControllerProvider =
    StateNotifierProvider<SettingsController, SettingsState>(
      (ref) => SettingsController(ref.watch(settingsStoreProvider)),
    );

final apiClientProvider = Provider.autoDispose<CertStoreApiClient>((ref) {
  final settings = ref.watch(settingsControllerProvider).settings;
  final client = CertStoreApiClient(
    baseUrl: settings.baseUrl,
    token: settings.token,
    timeout: Duration(seconds: settings.timeoutSeconds),
  );
  ref.onDispose(client.close);
  return client;
});

final backendVersionProvider = FutureProvider.autoDispose<BackendVersion>(
  (ref) => ref.watch(apiClientProvider).version(),
);

final dashboardProvider = FutureProvider.autoDispose<DashboardData>(
  (ref) => ref.watch(apiClientProvider).dashboard(),
);

class ScanQuery {
  const ScanQuery({this.page = 1, this.pageSize = 25, this.status = ''});
  final int page;
  final int pageSize;
  final String status;

  @override
  bool operator ==(Object other) =>
      other is ScanQuery &&
      page == other.page &&
      pageSize == other.pageSize &&
      status == other.status;

  @override
  int get hashCode => Object.hash(page, pageSize, status);
}

final scansProvider = FutureProvider.autoDispose
    .family<PagedResult<ScanSummary>, ScanQuery>((ref, query) {
      return ref
          .watch(apiClientProvider)
          .scans(
            page: query.page,
            pageSize: query.pageSize,
            status: query.status,
          );
    });

class CertificateQuery {
  const CertificateQuery({
    this.page = 1,
    this.pageSize = 50,
    this.query = '',
    this.severity = '',
    this.platform = '',
    this.store = '',
    this.scope = '',
    this.algorithm = '',
    this.caType = '',
    this.validity = '',
    this.sort = 'subject',
    this.order = 'asc',
    this.view = 'certificate',
  });
  final int page;
  final int pageSize;
  final String query;
  final String severity;
  final String platform;
  final String store;
  final String scope;
  final String algorithm;
  final String caType;
  final String validity;
  final String sort;
  final String order;
  final String view;

  @override
  bool operator ==(Object other) =>
      other is CertificateQuery &&
      page == other.page &&
      pageSize == other.pageSize &&
      query == other.query &&
      severity == other.severity &&
      platform == other.platform &&
      store == other.store &&
      scope == other.scope &&
      algorithm == other.algorithm &&
      caType == other.caType &&
      validity == other.validity &&
      sort == other.sort &&
      order == other.order &&
      view == other.view;

  @override
  int get hashCode => Object.hash(
    page,
    pageSize,
    query,
    severity,
    platform,
    store,
    scope,
    algorithm,
    caType,
    validity,
    sort,
    order,
    view,
  );
}

final certificatesProvider = FutureProvider.autoDispose
    .family<PagedResult<CertificateRecord>, CertificateQuery>((ref, query) {
      return ref
          .watch(apiClientProvider)
          .certificates(
            page: query.page,
            pageSize: query.pageSize,
            query: query.query,
            severity: query.severity,
            platform: query.platform,
            store: query.store,
            scope: query.scope,
            algorithm: query.algorithm,
            caType: query.caType,
            validity: query.validity,
            sort: query.sort,
            order: query.order,
            view: query.view,
          );
    });

final certificateProvider = FutureProvider.autoDispose
    .family<CertificateRecord, String>((ref, fingerprint) {
      return ref.watch(apiClientProvider).certificate(fingerprint);
    });

class FindingQuery {
  const FindingQuery({
    this.page = 1,
    this.pageSize = 50,
    this.query = '',
    this.severity = '',
    this.ruleId = '',
    this.scanId = '',
    this.platform = '',
  });
  final int page;
  final int pageSize;
  final String query;
  final String severity;
  final String ruleId;
  final String scanId;
  final String platform;

  @override
  bool operator ==(Object other) =>
      other is FindingQuery &&
      page == other.page &&
      pageSize == other.pageSize &&
      query == other.query &&
      severity == other.severity &&
      ruleId == other.ruleId &&
      scanId == other.scanId &&
      platform == other.platform;

  @override
  int get hashCode =>
      Object.hash(page, pageSize, query, severity, ruleId, scanId, platform);
}

final findingsProvider = FutureProvider.autoDispose
    .family<PagedResult<FindingRecord>, FindingQuery>((ref, query) {
      return ref
          .watch(apiClientProvider)
          .findings(
            page: query.page,
            pageSize: query.pageSize,
            query: query.query,
            severity: query.severity,
            ruleId: query.ruleId,
            scanId: query.scanId,
            platform: query.platform,
          );
    });

final baselinesProvider = FutureProvider.autoDispose<List<BaselineSummary>>(
  (ref) => ref.watch(apiClientProvider).baselines(),
);
