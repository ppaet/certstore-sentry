import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';
import '../../models/api_models.dart';

class CertificateDetailPage extends ConsumerWidget {
  const CertificateDetailPage({required this.fingerprint, super.key});
  final String fingerprint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final value = ref.watch(certificateProvider(fingerprint));
    return PageFrame(
      title: l10n.details,
      child: AsyncPanel(
        loading: value.isLoading,
        error: value.error,
        onRetry: () => ref.invalidate(certificateProvider(fingerprint)),
        child: value.valueOrNull == null
            ? null
            : _CertificateDetail(value.requireValue),
      ),
    );
  }
}

class _CertificateDetail extends ConsumerWidget {
  const _CertificateDetail(this.cert);
  final CertificateRecord cert;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final findings = ref.watch(
      findingsProvider(FindingQuery(query: cert.sha256)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cert.subject,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text('${l10n.issuer}: ${cert.issuer}'),
                const SizedBox(height: 16),
                _copyRow(context, l10n.sha256, cert.sha256),
                _copyRow(context, l10n.sha1, cert.sha1),
                _row(l10n.serial, cert.serialNumber),
                _row('SKI', cert.subjectKeyId),
                _row('AKI', cert.authorityKeyId),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth < 850
                ? constraints.maxWidth
                : (constraints.maxWidth - 16) / 2;
            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: width,
                  child: _section(context, l10n.validUntil, [
                    _row(l10n.validFrom, formatDate(cert.notBefore)),
                    _row(l10n.validUntil, formatDate(cert.notAfter)),
                    _row(l10n.remainingDays, '${cert.daysRemaining() ?? '—'}'),
                    _row(l10n.firstSeen, formatDate(cert.firstSeen)),
                    _row(l10n.lastSeen, formatDate(cert.lastSeen)),
                    _row(
                      l10n.baselineStatus,
                      cert.baselineStatus.isEmpty
                          ? l10n.unknown
                          : '${_baselineLabel(l10n, cert.baselineStatus)}${cert.baselineId.isEmpty ? '' : ' · ${cert.baselineId}'}',
                    ),
                    _row(l10n.selfSigned, cert.selfSigned ? l10n.yes : l10n.no),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, l10n.algorithm, [
                    _row(l10n.signatureAlgorithms, cert.signatureAlgorithm),
                    _row(
                      l10n.key,
                      '${cert.publicKeyAlgorithm} ${cert.keyBits > 0 ? cert.keyBits : ''} ${cert.curve}',
                    ),
                    _row(
                      l10n.basicConstraints,
                      cert.basicConstraintsValid ? l10n.yes : l10n.no,
                    ),
                    _row(l10n.ca, cert.isCa ? l10n.yes : l10n.no),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, l10n.keyUsage, [
                    _row(l10n.keyUsage, cert.keyUsage.join(', ')),
                    _row(
                      l10n.extendedKeyUsage,
                      cert.extendedKeyUsage.join(', '),
                    ),
                    _row(
                      l10n.san,
                      [
                        ...cert.dnsNames,
                        ...cert.ipAddresses,
                        ...cert.emailAddresses,
                        ...cert.uris,
                      ].join(', '),
                    ),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: _section(context, l10n.locations, [
                    for (final location in cert.locations)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(
                          '${location.platform} · ${location.scope}/${location.store}',
                        ),
                        subtitle: SelectableText(
                          '${location.trustStatus} ${location.source}',
                        ),
                      ),
                  ]),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(
          l10n.relatedFindings,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        findings.when(
          data: (result) => result.items.isEmpty
              ? EmptyState(message: l10n.noFindings)
              : Column(
                  children: [
                    for (final finding in result.items)
                      Card(
                        child: ListTile(
                          leading: RiskBadge(finding.severity),
                          title: Text('${finding.ruleId} · ${finding.title}'),
                          subtitle: Text(finding.fact),
                        ),
                      ),
                  ],
                ),
          loading: () => const LinearProgressIndicator(),
          error: (error, _) => Text('$error'),
        ),
      ],
    );
  }

  String _baselineLabel(AppLocalizations l10n, String status) =>
      switch (status) {
        'approved' => l10n.approved,
        'not_in_latest_baseline' => l10n.notInLatestBaseline,
        'not_evaluated' => l10n.notEvaluated,
        _ => status,
      };

  Widget _section(BuildContext context, String title, List<Widget> children) =>
      Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );
  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 160, child: Text(label)),
        Expanded(child: SelectableText(value.isEmpty ? '—' : value)),
      ],
    ),
  );
  Widget _copyRow(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(width: 160, child: Text(label)),
        Expanded(child: MonoText(value)),
        IconButton(
          tooltip: AppLocalizations.of(context).copy,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: value));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(AppLocalizations.of(context).copied)),
              );
            }
          },
          icon: const Icon(Icons.copy),
        ),
      ],
    ),
  );
}
