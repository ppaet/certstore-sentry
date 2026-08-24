import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../api/api_client.dart';
import '../../core/connection_security.dart';
import '../../core/providers.dart';
import '../../l10n/app_localizations.dart';

class ConnectionPage extends ConsumerStatefulWidget {
  const ConnectionPage({super.key});

  @override
  ConsumerState<ConnectionPage> createState() => _ConnectionPageState();
}

class _ConnectionPageState extends ConsumerState<ConnectionPage> {
  late final TextEditingController _url;
  late final TextEditingController _token;
  late final TextEditingController _timeout;
  bool _testing = false;
  String? _result;
  bool _success = false;

  @override
  void initState() {
    super.initState();
    final value = ref.read(settingsControllerProvider).settings;
    _url = TextEditingController(text: value.baseUrl);
    _token = TextEditingController(text: value.token);
    _timeout = TextEditingController(text: '${value.timeoutSeconds}');
  }

  @override
  void dispose() {
    _url.dispose();
    _token.dispose();
    _timeout.dispose();
    super.dispose();
  }

  Future<void> _test({bool save = false}) async {
    final l10n = AppLocalizations.of(context);
    final assessment = assessApiUrl(_url.text);
    final timeout = int.tryParse(_timeout.text);
    if (!assessment.valid || timeout == null || timeout < 3 || timeout > 120) {
      setState(() {
        _success = false;
        _result = assessment.message ?? 'Timeout must be between 3 and 120.';
      });
      return;
    }
    setState(() {
      _testing = true;
      _result = null;
    });
    final client = CertStoreApiClient(
      baseUrl: _url.text,
      token: _token.text,
      timeout: Duration(seconds: timeout),
    );
    try {
      final version = await client.version();
      if (!isSchemaCompatible(version.schemaVersion)) {
        throw ApiException(
          message: l10n.schemaIncompatible,
          code: 'schema_incompatible',
        );
      }
      if (!mounted) return;
      setState(() {
        _success = true;
        _result =
            '${l10n.connectionSuccess} · ${version.version} · API ${version.schemaVersion}';
      });
      if (save) {
        final current = ref.read(settingsControllerProvider).settings;
        await ref
            .read(settingsControllerProvider.notifier)
            .save(
              current.copyWith(
                baseUrl: normalizedBaseUrl(_url.text),
                token: _token.text,
                timeoutSeconds: timeout,
                configured: true,
              ),
            );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _success = false;
        _result =
            '${l10n.connectionFailure}: ${redactSecret('$error', _token.text)}';
      });
    } finally {
      client.close();
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final assessment = assessApiUrl(_url.text);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.shield_outlined, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          l10n.connectTitle,
                          style: Theme.of(context).textTheme.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text(l10n.connectSubtitle, textAlign: TextAlign.center),
                        const SizedBox(height: 24),
                        TextField(
                          key: const Key('connection-url'),
                          controller: _url,
                          keyboardType: TextInputType.url,
                          autofillHints: const [AutofillHints.url],
                          decoration: InputDecoration(
                            labelText: l10n.apiBaseUrl,
                            prefixIcon: const Icon(Icons.link),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          key: const Key('connection-token'),
                          controller: _token,
                          obscureText: true,
                          enableSuggestions: false,
                          autocorrect: false,
                          decoration: InputDecoration(
                            labelText: l10n.token,
                            helperText: l10n.tokenHint,
                            prefixIcon: const Icon(Icons.key),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _timeout,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.timeout,
                            prefixIcon: const Icon(Icons.timer_outlined),
                          ),
                        ),
                        const SizedBox(height: 12),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            assessment.local
                                ? Icons.computer
                                : Icons.cloud_outlined,
                          ),
                          title: Text(
                            assessment.local
                                ? l10n.localConnection
                                : l10n.remoteConnection,
                          ),
                          subtitle: Text(
                            assessment.secure ? l10n.secure : l10n.insecure,
                          ),
                        ),
                        if (assessment.warnsAboutTransport)
                          Card(
                            color: Theme.of(context).colorScheme.errorContainer,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  const Icon(Icons.warning_amber),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(l10n.insecureRemoteWarning),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_result != null) ...[
                          const SizedBox(height: 12),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _result!,
                              key: const Key('connection-result'),
                              style: TextStyle(
                                color: _success
                                    ? Colors.green.shade700
                                    : Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            OutlinedButton.icon(
                              onPressed: _testing ? null : () => _test(),
                              icon: const Icon(Icons.wifi_tethering),
                              label: Text(l10n.testConnection),
                            ),
                            FilledButton.icon(
                              key: const Key('connection-save'),
                              onPressed: _testing
                                  ? null
                                  : () => _test(save: true),
                              icon: _testing
                                  ? const SizedBox.square(
                                      dimension: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.arrow_forward),
                              label: Text(l10n.save),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
