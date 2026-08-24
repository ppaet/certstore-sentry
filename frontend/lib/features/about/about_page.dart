import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/connection_security.dart';
import '../../core/documentation_link.dart';
import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';

class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const documentationUrl =
        'https://github.com/ppaet/certstore-sentry/tree/main/docs';
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider).settings;
    final version = ref.watch(backendVersionProvider);
    final assessment = assessApiUrl(settings.baseUrl);
    return PageFrame(
      title: l10n.about,
      actions: [
        IconButton(
          tooltip: l10n.testAgain,
          onPressed: () => ref.invalidate(backendVersionProvider),
          icon: const Icon(Icons.refresh),
        ),
      ],
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          SizedBox(
            width: 420,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.diagnostics,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    _row(l10n.endpoint, settings.baseUrl),
                    _row(
                      l10n.connectionType,
                      assessment.local ? l10n.local : l10n.remote,
                    ),
                    _row(
                      l10n.platform,
                      kIsWeb ? 'web' : defaultTargetPlatform.name,
                    ),
                    version.when(
                      data: (value) => Column(
                        children: [
                          _row(l10n.backendVersion, value.version),
                          _row(l10n.schemaVersion, value.schemaVersion),
                        ],
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => SelectableText('$error'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(
            width: 420,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.privacy,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.key_off_outlined),
                        const SizedBox(width: 12),
                        Expanded(child: Text(l10n.noPrivateKeys)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _row(l10n.frontendVersion, '1.0.0'),
                    _row(l10n.license, 'Apache-2.0'),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        if (openDocumentationUrl(documentationUrl)) {
                          return;
                        }
                        await Clipboard.setData(
                          const ClipboardData(text: documentationUrl),
                        );
                        if (context.mounted) {
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(l10n.copied)));
                        }
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: Text(l10n.openDocumentation),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 150, child: Text(label)),
        Expanded(child: SelectableText(value)),
      ],
    ),
  );
}
