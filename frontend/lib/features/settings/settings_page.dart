import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../core/connection_security.dart';
import '../../core/providers.dart';
import '../../core/ui.dart';
import '../../l10n/app_localizations.dart';

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  late final TextEditingController _url;
  late final TextEditingController _token;
  late final TextEditingController _timeout;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(settingsControllerProvider).settings;
    _url = TextEditingController(text: settings.baseUrl);
    _token = TextEditingController(text: settings.token);
    _timeout = TextEditingController(text: '${settings.timeoutSeconds}');
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    _timeout.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final current = ref.read(settingsControllerProvider).settings;
    final seconds = int.tryParse(_timeout.text)?.clamp(3, 120).toInt() ?? 15;
    await ref
        .read(settingsControllerProvider.notifier)
        .save(
          current.copyWith(
            baseUrl: normalizedBaseUrl(_url.text),
            token: _token.text,
            timeoutSeconds: seconds,
            configured: true,
          ),
        );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).connectionSuccess)),
      );
    }
  }

  Future<void> _testConnection() async {
    final l10n = AppLocalizations.of(context);
    CertStoreApiClient? api;
    try {
      final seconds = int.tryParse(_timeout.text)?.clamp(3, 120).toInt() ?? 15;
      api = CertStoreApiClient(
        baseUrl: _url.text,
        token: _token.text,
        timeout: Duration(seconds: seconds),
      );
      final version = await api.version();
      if (!isSchemaCompatible(version.schemaVersion)) {
        throw ApiException(
          code: 'schema_incompatible',
          message: l10n.incompatibleSchema,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.connectionSuccess} · ${version.version}'),
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${l10n.connectionFailure}: $error')),
        );
      }
    } finally {
      api?.close();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsControllerProvider).settings;
    final assessment = assessApiUrl(_url.text);
    return PageFrame(
      title: l10n.settings,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _url,
              decoration: InputDecoration(labelText: l10n.apiBaseUrl),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _token,
              obscureText: true,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: l10n.token,
                helperText: l10n.tokenHint,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _timeout,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: l10n.timeout),
            ),
            if (assessment.warnsAboutTransport) ...[
              const SizedBox(height: 12),
              Card(
                color: Theme.of(context).colorScheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(l10n.insecureRemoteWarning),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text(l10n.language, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(value: 'zh', label: Text(l10n.chinese)),
                ButtonSegment(value: 'en', label: Text(l10n.english)),
              ],
              selected: {settings.locale.languageCode},
              onSelectionChanged: (value) => ref
                  .read(settingsControllerProvider.notifier)
                  .setLocale(Locale(value.first)),
            ),
            const SizedBox(height: 24),
            Text(l10n.theme, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: const Icon(Icons.brightness_auto),
                  label: Text(l10n.systemTheme),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: const Icon(Icons.light_mode),
                  label: Text(l10n.lightTheme),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: const Icon(Icons.dark_mode),
                  label: Text(l10n.darkTheme),
                ),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (value) => ref
                  .read(settingsControllerProvider.notifier)
                  .setTheme(value.first),
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  onPressed: _testConnection,
                  icon: const Icon(Icons.wifi_tethering),
                  label: Text(l10n.testConnection),
                ),
                FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save),
                  label: Text(l10n.save),
                ),
                OutlinedButton.icon(
                  onPressed: () async {
                    await ref.read(settingsControllerProvider.notifier).clear();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.cacheCleared)),
                      );
                    }
                  },
                  icon: const Icon(Icons.delete_outline),
                  label: Text(l10n.clearCache),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
