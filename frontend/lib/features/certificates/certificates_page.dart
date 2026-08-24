import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/export_service.dart';
import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class CertificatesPage extends ConsumerStatefulWidget {
  const CertificatesPage({super.key});
  @override
  ConsumerState<CertificatesPage> createState() => _CertificatesPageState();
}

class _CertificatesPageState extends ConsumerState<CertificatesPage> {
  final search = TextEditingController();
  final platformController = TextEditingController();
  final storeController = TextEditingController();
  final scopeController = TextEditingController();
  final algorithmController = TextEditingController();
  int page = 1;
  String query = '',
      severity = '',
      caType = '',
      validity = '',
      platform = '',
      store = '',
      scope = '',
      algorithm = '',
      sort = 'subject',
      order = 'asc',
      view = 'certificate';

  @override
  void dispose() {
    search.dispose();
    platformController.dispose();
    storeController.dispose();
    scopeController.dispose();
    algorithmController.dispose();
    super.dispose();
  }

  CertificateQuery get current => CertificateQuery(
    page: page,
    query: query,
    severity: severity,
    platform: platform,
    store: store,
    scope: scope,
    algorithm: algorithm,
    caType: caType,
    validity: validity,
    sort: sort,
    order: order,
    view: view,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(certificatesProvider(current));
    return PageFrame(
      title: l10n.certificates,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('certificate-search'),
            controller: search,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: l10n.search,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip: l10n.clearFilters,
                onPressed: () => setState(() {
                  search.clear();
                  platformController.clear();
                  storeController.clear();
                  scopeController.clear();
                  algorithmController.clear();
                  query = '';
                  severity = '';
                  caType = '';
                  validity = '';
                  platform = '';
                  store = '';
                  scope = '';
                  algorithm = '';
                  sort = 'subject';
                  order = 'asc';
                  page = 1;
                }),
                icon: const Icon(Icons.clear),
              ),
            ),
            onSubmitted: (text) => setState(() {
              query = text.trim();
              page = 1;
            }),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _filter(
                l10n.findings,
                severity,
                [
                  ('', l10n.all),
                  ('critical', l10n.critical),
                  ('high', l10n.high),
                  ('medium', l10n.medium),
                  ('low', l10n.low),
                  ('info', l10n.info),
                ],
                (v) => setState(() {
                  severity = v;
                  page = 1;
                }),
              ),
              _textFilter(
                l10n.platform,
                platformController,
                (value) => setState(() {
                  platform = value;
                  page = 1;
                }),
              ),
              _textFilter(
                l10n.store,
                storeController,
                (value) => setState(() {
                  store = value;
                  page = 1;
                }),
              ),
              _textFilter(
                l10n.scope,
                scopeController,
                (value) => setState(() {
                  scope = value;
                  page = 1;
                }),
              ),
              _textFilter(
                l10n.algorithm,
                algorithmController,
                (value) => setState(() {
                  algorithm = value;
                  page = 1;
                }),
              ),
              _filter(
                l10n.sort,
                sort,
                [
                  ('subject', l10n.subject),
                  ('issuer', l10n.issuer),
                  ('not_after', l10n.validUntil),
                  ('not_before', l10n.validFrom),
                  ('sha256', l10n.sha256),
                ],
                (value) => setState(() {
                  sort = value;
                  page = 1;
                }),
              ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(value: 'asc', label: Text(l10n.ascending)),
                  ButtonSegment(value: 'desc', label: Text(l10n.descending)),
                ],
                selected: {order},
                onSelectionChanged: (value) => setState(() {
                  order = value.first;
                  page = 1;
                }),
              ),
              _filter(
                l10n.ca,
                caType,
                [
                  ('', l10n.all),
                  ('root', l10n.rootCa),
                  ('intermediate', l10n.intermediateCa),
                  ('end_entity', l10n.endEntity),
                ],
                (v) => setState(() {
                  caType = v;
                  page = 1;
                }),
              ),
              _filter(
                l10n.validUntil,
                validity,
                [
                  ('', l10n.all),
                  ('valid', l10n.status),
                  ('expired', l10n.expired),
                  ('expiring_30', l10n.expiring30),
                  ('not_yet_valid', l10n.notYetValid),
                ],
                (v) => setState(() {
                  validity = v;
                  page = 1;
                }),
              ),
              SegmentedButton<String>(
                segments: [
                  ButtonSegment(
                    value: 'certificate',
                    label: Text(l10n.certificates),
                  ),
                  ButtonSegment(
                    value: 'installation',
                    label: Text(l10n.installationCount),
                  ),
                ],
                selected: {view},
                onSelectionChanged: (v) => setState(() {
                  view = v.first;
                  page = 1;
                }),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AsyncPanel(
            loading: value.isLoading,
            error: value.error,
            onRetry: () => ref.invalidate(certificatesProvider(current)),
            child: value.valueOrNull == null
                ? null
                : _CertificateList(
                    result: value.requireValue,
                    onPage: (value) => setState(() => page = value),
                    onExport: (format) =>
                        _export(value.requireValue.items, format),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filter(
    String label,
    String value,
    List<(String, String)> options,
    ValueChanged<String> onChanged,
  ) => SizedBox(
    width: 210,
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.$1, child: Text(option.$2)),
      ],
      onChanged: (value) => onChanged(value ?? ''),
    ),
  );

  Widget _textFilter(
    String label,
    TextEditingController controller,
    ValueChanged<String> onSubmitted,
  ) => SizedBox(
    width: 180,
    child: TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(labelText: label),
      onSubmitted: (value) => onSubmitted(value.trim()),
    ),
  );

  Future<void> _export(List<CertificateRecord> items, String format) async {
    final content = format == 'json'
        ? const JsonEncoder.withIndent('  ')
              .convert(items.map((item) => item.toJson()).toList())
        : _csv(items);
    final path = await exportText(
      'certificates-page-$page.$format',
      content,
      format == 'json' ? 'application/json' : 'text/csv',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppLocalizations.of(context).exportScopeLoaded} $path',
          ),
        ),
      );
    }
  }

  String _csv(List<CertificateRecord> items) {
    String cell(Object? value) => '"${'$value'.replaceAll('"', '""')}"';
    return [
      'sha256,subject,issuer,serial_number,not_before,not_after,is_ca,locations',
      for (final item in items)
        [
          item.sha256,
          item.subject,
          item.issuer,
          item.serialNumber,
          item.notBefore?.toIso8601String(),
          item.notAfter?.toIso8601String(),
          item.isCa,
          item.locations.length,
        ].map(cell).join(','),
    ].join('\n');
  }
}

class _CertificateList extends StatelessWidget {
  const _CertificateList({
    required this.result,
    required this.onPage,
    required this.onExport,
  });
  final PagedResult<CertificateRecord> result;
  final ValueChanged<int> onPage;
  final ValueChanged<String> onExport;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (result.items.isEmpty) return EmptyState(message: l10n.noCertificates);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => onExport('json'),
              icon: const Icon(Icons.data_object),
              label: Text(l10n.exportJson),
            ),
            OutlinedButton.icon(
              onPressed: () => onExport('csv'),
              icon: const Icon(Icons.table_view),
              label: Text(l10n.exportCsv),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final cert in result.items)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 10,
              ),
              leading: Icon(
                cert.isCa
                    ? Icons.account_tree
                    : Icons.workspace_premium_outlined,
              ),
              title: Text(
                cert.subject.isEmpty ? cert.sha256 : cert.subject,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${l10n.issuer}: ${cert.issuer}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  MonoText(cert.sha256, selectable: false),
                ],
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.go('/certificates/${cert.sha256}'),
            ),
          ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '${l10n.page} ${result.pagination.page} · ${result.pagination.total}',
            ),
            IconButton(
              tooltip: l10n.previous,
              onPressed: result.pagination.page > 1
                  ? () => onPage(result.pagination.page - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: l10n.next,
              onPressed: result.pagination.hasMore
                  ? () => onPage(result.pagination.page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    );
  }
}
