import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class BaselinesPage extends ConsumerWidget {
  const BaselinesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final baselines = ref.watch(baselinesProvider);
    return PageFrame(
      title: l10n.baselines,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            onPressed: () => _create(context, ref),
            icon: const Icon(Icons.add),
            label: Text(l10n.createBaseline),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l10n.baselineExplanation)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          AsyncPanel(
            loading: baselines.isLoading,
            error: baselines.error,
            onRetry: () => ref.invalidate(baselinesProvider),
            child: baselines.valueOrNull == null
                ? null
                : _list(context, ref, baselines.requireValue),
          ),
        ],
      ),
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    List<BaselineSummary> items,
  ) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return EmptyState(
        message: l10n.noBaselines,
        icon: Icons.fact_check_outlined,
      );
    }
    return Column(
      children: [
        for (final baseline in items)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 8,
              ),
              leading: const Icon(Icons.fact_check_outlined),
              title: Text(baseline.id),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatDate(baseline.createdAt)} · ${baseline.entryCount} ${l10n.certificates}',
                  ),
                  MonoText(baseline.digest, selectable: false),
                ],
              ),
              trailing: Wrap(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: l10n.verify,
                    onPressed: () => _verify(context, ref, baseline),
                    icon: const Icon(Icons.verified_outlined),
                  ),
                  IconButton(
                    tooltip: l10n.diff,
                    onPressed: () => _diff(context, ref, baseline),
                    icon: const Icon(Icons.compare_arrows),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _create(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final scans = await ref.read(apiClientProvider).scans(pageSize: 100);
    if (!context.mounted) return;
    if (scans.items.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.noScans)));
      return;
    }
    final controller = TextEditingController(
      text:
          'approved-${DateTime.now().toUtc().toIso8601String().substring(0, 10)}',
    );
    var selected = scans.items.first.id;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l10n.createBaseline),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.baselineExplanation),
                const SizedBox(height: 16),
                TextField(
                  controller: controller,
                  decoration: InputDecoration(labelText: l10n.baselineName),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selected,
                  decoration: InputDecoration(labelText: l10n.scans),
                  items: [
                    for (final scan in scans.items)
                      DropdownMenuItem(
                        value: scan.id,
                        child: Text(
                          '${formatDate(scan.completedAt)} · ${scan.platform}',
                        ),
                      ),
                  ],
                  onChanged: (value) =>
                      setState(() => selected = value ?? selected),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.confirm),
            ),
          ],
        ),
      ),
    );
    if (confirmed == true && controller.text.trim().isNotEmpty) {
      await ref
          .read(apiClientProvider)
          .createBaseline(selected, controller.text.trim());
      ref.invalidate(baselinesProvider);
    }
    controller.dispose();
  }

  Future<void> _verify(
    BuildContext context,
    WidgetRef ref,
    BaselineSummary baseline,
  ) async {
    try {
      final verified = await ref
          .read(apiClientProvider)
          .verifyBaseline(baseline.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              verified
                  ? AppLocalizations.of(context).verified
                  : AppLocalizations.of(context).connectionFailure,
            ),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    }
  }

  Future<void> _diff(
    BuildContext context,
    WidgetRef ref,
    BaselineSummary baseline,
  ) async {
    final scans = await ref.read(apiClientProvider).scans(pageSize: 1);
    if (scans.items.isEmpty) return;
    final changes = await ref
        .read(apiClientProvider)
        .baselineDiff(baseline.id, scans.items.first.id);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context).diff),
        content: SizedBox(
          width: 700,
          child: changes.isEmpty
              ? Text(AppLocalizations.of(context).noData)
              : ListView(
                  shrinkWrap: true,
                  children: [
                    for (final change in changes)
                      ListTile(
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
  }
}
