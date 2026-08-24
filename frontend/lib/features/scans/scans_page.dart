import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class ScansPage extends ConsumerStatefulWidget {
  const ScansPage({super.key});
  @override
  ConsumerState<ScansPage> createState() => _ScansPageState();
}

class _ScansPageState extends ConsumerState<ScansPage> {
  int page = 1;
  String status = '';
  bool scanning = false;

  Future<void> _scan() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => scanning = true);
    try {
      final api = ref.read(apiClientProvider);
      await api.waitForScan(await api.startScan());
      if (!mounted) return;
      ref.invalidate(scansProvider);
      ref.invalidate(dashboardProvider);
    } on ApiException catch (error) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              error.statusCode == 409 ? l10n.scanInProgress : error.message,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final query = ScanQuery(page: page, status: status);
    final value = ref.watch(scansProvider(query));
    return PageFrame(
      title: l10n.scans,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            onPressed: scanning ? null : _scan,
            icon: const Icon(Icons.play_arrow),
            label: Text(l10n.startScan),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: SizedBox(
              width: 220,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: status,
                decoration: InputDecoration(labelText: l10n.status),
                items: [
                  DropdownMenuItem(value: '', child: Text(l10n.all)),
                  const DropdownMenuItem(
                    value: 'completed',
                    child: Text('completed'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  status = value ?? '';
                  page = 1;
                }),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AsyncPanel(
            loading: value.isLoading,
            error: value.error,
            onRetry: () => ref.invalidate(scansProvider(query)),
            child: value.valueOrNull == null
                ? null
                : _ScanList(
                    result: value.requireValue,
                    onPage: (value) => setState(() => page = value),
                    onCompare: (scan) =>
                        _compare(value.requireValue.items, scan),
                    onDetails: _details,
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _details(ScanSummary scan) => showDialog<void>(
    context: context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      return AlertDialog(
        title: Text(l10n.details),
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonoText(scan.id),
              const SizedBox(height: 12),
              Text('${l10n.status}: ${scan.status}'),
              Text('${l10n.platform}: ${scan.platform}'),
              Text('${l10n.startedAt}: ${formatDate(scan.startedAt)}'),
              Text('${l10n.completedAt}: ${formatDate(scan.completedAt)}'),
              Text(
                '${scan.certificateCount} ${l10n.certificates} · ${scan.findingCount} ${l10n.findings}',
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  RiskBadge(scan.riskLevel),
                  const SizedBox(width: 12),
                  Text('${l10n.riskScore}: ${scan.riskScore}'),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(MaterialLocalizations.of(context).closeButtonLabel),
          ),
        ],
      );
    },
  );

  Future<void> _compare(List<ScanSummary> scans, ScanSummary to) async {
    if (scans.length < 2) return;
    final from = scans.firstWhere(
      (item) => item.id != to.id,
      orElse: () => scans.first,
    );
    try {
      final changes = await ref
          .read(apiClientProvider)
          .scanDiff(from.id, to.id);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(AppLocalizations.of(context).compareScans),
          content: SizedBox(
            width: 700,
            child: changes.isEmpty
                ? Text(AppLocalizations.of(context).noData)
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final change in changes)
                        ListTile(
                          leading: Icon(
                            change.type == 'added'
                                ? Icons.add_circle_outline
                                : change.type == 'removed'
                                ? Icons.remove_circle_outline
                                : Icons.sync_alt,
                          ),
                          title: Text(change.type),
                          subtitle: MonoText(change.fingerprint),
                        ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(MaterialLocalizations.of(context).closeButtonLabel),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }
}

class _ScanList extends StatelessWidget {
  const _ScanList({
    required this.result,
    required this.onPage,
    required this.onCompare,
    required this.onDetails,
  });
  final PagedResult<ScanSummary> result;
  final ValueChanged<int> onPage;
  final ValueChanged<ScanSummary> onCompare;
  final ValueChanged<ScanSummary> onDetails;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (result.items.isEmpty) return EmptyState(message: l10n.noScans);
    return Column(
      children: [
        for (final scan in result.items)
          Card(
            child: ListTile(
              onTap: () => onDetails(scan),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 8,
              ),
              leading: const Icon(Icons.radar),
              title: Text('${formatDate(scan.startedAt)} · ${scan.platform}'),
              subtitle: Text(
                '${scan.status} · ${scan.certificateCount} ${l10n.certificates} · ${scan.findingCount} ${l10n.findings}',
              ),
              trailing: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  RiskBadge(scan.riskLevel),
                  IconButton(
                    tooltip: l10n.compareScans,
                    onPressed: () => onCompare(scan),
                    icon: const Icon(Icons.compare_arrows),
                  ),
                ],
              ),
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
