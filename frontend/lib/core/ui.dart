import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/api_models.dart';

class PageFrame extends StatelessWidget {
  const PageFrame({
    required this.title,
    required this.child,
    this.actions = const [],
    super.key,
  });
  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverAppBar.large(
        automaticallyImplyLeading: false,
        title: Text(title),
        actions: actions,
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width < 640 ? 16 : 24,
          8,
          MediaQuery.sizeOf(context).width < 640 ? 16 : 24,
          32,
        ),
        sliver: SliverToBoxAdapter(child: child),
      ),
    ],
  );
}

class AsyncPanel extends StatelessWidget {
  const AsyncPanel({
    required this.loading,
    required this.onRetry,
    this.error,
    this.child,
    super.key,
  });
  final bool loading;
  final Object? error;
  final VoidCallback onRetry;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (loading) {
      return Semantics(
        label: l10n.loading,
        child: const Center(
          child: Padding(
            padding: EdgeInsets.all(48),
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 40),
              const SizedBox(height: 12),
              Text(l10n.offline, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              SelectableText('$error', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }
    return child ?? const SizedBox.shrink();
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.message,
    this.icon = Icons.inbox_outlined,
    super.key,
  });
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 42,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class RiskBadge extends StatelessWidget {
  const RiskBadge(this.severity, {super.key});
  final RiskSeverity severity;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, icon, color) = switch (severity) {
      RiskSeverity.critical => (
        AppLocalizations.of(context).critical,
        Icons.error,
        scheme.error,
      ),
      RiskSeverity.high => (
        AppLocalizations.of(context).high,
        Icons.warning,
        scheme.error,
      ),
      RiskSeverity.medium => (
        AppLocalizations.of(context).medium,
        Icons.warning_amber,
        Colors.orange.shade800,
      ),
      RiskSeverity.low => (
        AppLocalizations.of(context).low,
        Icons.info,
        Colors.blue.shade700,
      ),
      RiskSeverity.info => (
        AppLocalizations.of(context).info,
        Icons.info_outline,
        scheme.primary,
      ),
      RiskSeverity.needsReview => (
        'needs_review',
        Icons.rate_review,
        Colors.purple,
      ),
      RiskSeverity.unknown => (
        AppLocalizations.of(context).unknown,
        Icons.help_outline,
        scheme.outline,
      ),
    };
    return Semantics(
      label: label,
      child: Chip(
        avatar: Icon(icon, size: 16, color: color),
        label: Text(label),
        side: BorderSide(color: color.withValues(alpha: .5)),
      ),
    );
  }
}

String formatDate(DateTime? value) => value == null
    ? '—'
    : value.toLocal().toIso8601String().replaceFirst('T', ' ').split('.').first;

class MonoText extends StatelessWidget {
  const MonoText(this.value, {this.selectable = true, super.key});
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium
        ?.copyWith(fontFamily: 'monospace', height: 1.45);
    return selectable
        ? SelectableText(value.isEmpty ? '—' : value, style: style)
        : Text(value.isEmpty ? '—' : value, style: style);
  }
}
