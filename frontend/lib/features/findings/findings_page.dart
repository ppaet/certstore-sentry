import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class FindingsPage extends ConsumerStatefulWidget {
  const FindingsPage({super.key});
  @override
  ConsumerState<FindingsPage> createState() => _FindingsPageState();
}

class _FindingsPageState extends ConsumerState<FindingsPage> {
  final search = TextEditingController();
  final platformController = TextEditingController();
  final scanController = TextEditingController();
  int page = 1;
  String query = '', severity = '', ruleId = '', platform = '', scanId = '';

  @override
  void dispose() {
    search.dispose();
    platformController.dispose();
    scanController.dispose();
    super.dispose();
  }

  FindingQuery get current => FindingQuery(
    page: page,
    query: query,
    severity: severity,
    ruleId: ruleId,
    platform: platform,
    scanId: scanId,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(findingsProvider(current));
    final severityCounts = ref
        .watch(dashboardProvider)
        .valueOrNull
        ?.severityCounts;
    return PageFrame(
      title: l10n.findings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.rate_review_outlined),
                  const SizedBox(width: 12),
                  Expanded(child: Text(l10n.needsReviewNote)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (severityCounts != null) ...[
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final entry in severityCounts.entries)
                  Semantics(
                    label: '${entry.key}: ${entry.value}',
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RiskBadge(riskSeverityFromJson(entry.key)),
                        const SizedBox(width: 6),
                        Text('${entry.value}'),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            key: const Key('finding-search'),
            controller: search,
            decoration: InputDecoration(
              labelText: l10n.search,
              prefixIcon: const Icon(Icons.search),
            ),
            textInputAction: TextInputAction.search,
            onSubmitted: (value) => setState(() {
              query = value.trim();
              page = 1;
            }),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: severity,
                  decoration: InputDecoration(labelText: l10n.findings),
                  items: [
                    DropdownMenuItem(value: '', child: Text(l10n.all)),
                    DropdownMenuItem(
                      value: 'critical',
                      child: Text(l10n.critical),
                    ),
                    DropdownMenuItem(value: 'high', child: Text(l10n.high)),
                    DropdownMenuItem(value: 'medium', child: Text(l10n.medium)),
                    DropdownMenuItem(value: 'low', child: Text(l10n.low)),
                    DropdownMenuItem(value: 'info', child: Text(l10n.info)),
                    const DropdownMenuItem(
                      value: 'needs_review',
                      child: Text('needs_review'),
                    ),
                  ],
                  onChanged: (value) => setState(() {
                    severity = value ?? '';
                    page = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextField(
                  controller: platformController,
                  decoration: InputDecoration(labelText: l10n.platform),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => setState(() {
                    platform = value.trim();
                    page = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 260,
                child: TextField(
                  controller: scanController,
                  decoration: InputDecoration(labelText: l10n.scans),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (value) => setState(() {
                    scanId = value.trim();
                    page = 1;
                  }),
                ),
              ),
              SizedBox(
                width: 220,
                child: TextField(
                  decoration: InputDecoration(
                    labelText: l10n.rule,
                    hintText: 'CSS001',
                  ),
                  onSubmitted: (value) => setState(() {
                    ruleId = value.trim().toUpperCase();
                    page = 1;
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AsyncPanel(
            loading: value.isLoading,
            error: value.error,
            onRetry: () => ref.invalidate(findingsProvider(current)),
            child: value.valueOrNull == null
                ? null
                : _FindingList(
                    result: value.requireValue,
                    onPage: (value) => setState(() => page = value),
                  ),
          ),
        ],
      ),
    );
  }
}

class _FindingList extends StatelessWidget {
  const _FindingList({required this.result, required this.onPage});
  final PagedResult<FindingRecord> result;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (result.items.isEmpty) {
      return EmptyState(
        message: l10n.noFindings,
        icon: Icons.fact_check_outlined,
      );
    }
    return Column(
      children: [
        for (final finding in result.items)
          Card(
            child: ExpansionTile(
              leading: RiskBadge(finding.severity),
              title: Text('${finding.ruleId} · ${finding.title}'),
              subtitle: Text(
                finding.fact,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: IconButton(
                tooltip: l10n.details,
                onPressed: () =>
                    context.go('/certificates/${finding.fingerprint}'),
                icon: const Icon(Icons.open_in_new),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              expandedCrossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _section(context, l10n.fact, finding.fact),
                _section(context, l10n.riskExplanation, finding.risk),
                _section(
                  context,
                  l10n.evidence,
                  const JsonEncoder.withIndent('  ').convert(finding.evidence),
                ),
                _section(context, l10n.manualReview, finding.review),
                _section(context, l10n.sha256, finding.fingerprint, mono: true),
              ],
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

  Widget _section(
    BuildContext context,
    String title,
    String value, {
    bool mono = false,
  }) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        mono ? MonoText(value) : SelectableText(value.isEmpty ? '—' : value),
      ],
    ),
  );
}
