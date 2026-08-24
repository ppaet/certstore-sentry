import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});
  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  bool _scanning = false;

  Future<void> _scan() async {
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    setState(() => _scanning = true);
    try {
      final api = ref.read(apiClientProvider);
      final job = await api.startScan();
      await api.waitForScan(job);
      if (!mounted) return;
      ref.invalidate(dashboardProvider);
      ref.invalidate(scansProvider);
      ref.invalidate(certificatesProvider);
      ref.invalidate(findingsProvider);
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(l10n.scanStarted)));
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 409
          ? l10n.scanInProgress
          : '${l10n.scanFailed}: ${error.message}';
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(dashboardProvider);
    return PageFrame(
      title: l10n.dashboard,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: FilledButton.icon(
            key: const Key('start-scan'),
            onPressed: _scanning ? null : _scan,
            icon: _scanning
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.play_arrow),
            label: Text(l10n.startScan),
          ),
        ),
      ],
      child: AsyncPanel(
        loading: value.isLoading,
        error: value.error,
        onRetry: () => ref.invalidate(dashboardProvider),
        child: value.valueOrNull == null
            ? null
            : _Dashboard(data: value.requireValue),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.data});
  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!data.hasData) {
      return EmptyState(message: l10n.noData, icon: Icons.radar);
    }
    final cards = [
      (l10n.certificateCount, data.certificateCount, Icons.workspace_premium),
      (
        l10n.installationCount,
        data.installationCount,
        Icons.location_on_outlined,
      ),
      (l10n.rootCa, data.certificateTypes['root_ca'] ?? 0, Icons.account_tree),
      (
        l10n.intermediateCa,
        data.certificateTypes['intermediate_ca'] ?? 0,
        Icons.fork_right,
      ),
      (
        l10n.endEntity,
        data.certificateTypes['end_entity'] ?? 0,
        Icons.badge_outlined,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.latestScan != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              children: [
                const Icon(Icons.schedule),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${l10n.completedAt}: ${formatDate(data.latestScan!.completedAt)} · ${data.latestScan!.platform}',
                  ),
                ),
                RiskBadge(data.latestScan!.riskLevel),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < 600
                ? constraints.maxWidth
                : constraints.maxWidth < 1000
                ? (constraints.maxWidth - 16) / 2
                : (constraints.maxWidth - 64) / 5;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final item in cards)
                  SizedBox(
                    width: width,
                    child: _MetricCard(
                      label: item.$1,
                      value: item.$2,
                      icon: item.$3,
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < 900
                ? constraints.maxWidth
                : (constraints.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: width,
                  child: _DistributionCard(
                    title: l10n.findings,
                    values: data.severityCounts,
                    icon: Icons.report,
                  ),
                ),
                SizedBox(width: width, child: _ExpiryCard(data.validityCounts)),
                SizedBox(
                  width: width,
                  child: _DistributionCard(
                    title: l10n.storeDistribution,
                    values: data.storeDistribution,
                    icon: Icons.storage,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _DistributionCard(
                    title: l10n.signatureAlgorithms,
                    values: data.signatureAlgorithms,
                    icon: Icons.draw,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: _DistributionCard(
                    title: l10n.publicKeyAlgorithms,
                    values: data.publicKeyAlgorithms,
                    icon: Icons.key,
                  ),
                ),
                SizedBox(width: width, child: _RecentScans(data.recentScans)),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final int value;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(icon, size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text(label),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _DistributionCard extends StatelessWidget {
  const _DistributionCard({
    required this.title,
    required this.values,
    required this.icon,
  });
  final String title;
  final Map<String, int> values;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final entries = values.entries.where((item) => item.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final shown = entries.take(8).toList();
    final summary = shown
        .map((item) => '${item.key}: ${item.value}')
        .join(', ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (shown.isEmpty)
              Text(AppLocalizations.of(context).noData)
            else ...[
              Semantics(
                label: '$title. $summary',
                child: ExcludeSemantics(
                  child: SizedBox(
                    height: 150,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 26,
                        sectionsSpace: 2,
                        sections: [
                          for (var i = 0; i < shown.length; i++)
                            PieChartSectionData(
                              value: shown[i].value.toDouble(),
                              title: '${shown[i].value}',
                              radius: 48,
                              color: Colors
                                  .primaries[i % Colors.primaries.length]
                                  .shade400,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              for (final item in shown)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(item.key, overflow: TextOverflow.ellipsis),
                      ),
                      Text('${item.value}'),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ExpiryCard extends StatelessWidget {
  const _ExpiryCard(this.values);
  final Map<String, int> values;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _DistributionCard(
      title: l10n.validUntil,
      icon: Icons.event,
      values: {
        l10n.expired: values['expired'] ?? 0,
        l10n.expiring30: values['expiring_30'] ?? 0,
        l10n.expiring60: values['expiring_60'] ?? 0,
        l10n.expiring90: values['expiring_90'] ?? 0,
        l10n.notYetValid: values['not_yet_valid'] ?? 0,
      },
    );
  }
}

class _RecentScans extends StatelessWidget {
  const _RecentScans(this.scans);
  final List<ScanSummary> scans;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppLocalizations.of(context).recentScans,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          for (final scan in scans.take(6))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.radar),
              title: Text(formatDate(scan.completedAt)),
              subtitle: Text(
                '${scan.platform} · ${scan.certificateCount} ${AppLocalizations.of(context).certificates}',
              ),
              trailing: RiskBadge(scan.riskLevel),
            ),
        ],
      ),
    ),
  );
}
