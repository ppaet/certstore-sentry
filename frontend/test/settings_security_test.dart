import 'package:certstore_sentry/core/connection_security.dart';
import 'package:certstore_sentry/core/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('URL assessment permits loopback HTTP and warns for remote HTTP', () {
    final local = assessApiUrl('http://127.0.0.1:8787/');
    expect(local.valid, isTrue);
    expect(local.local, isTrue);
    expect(local.warnsAboutTransport, isFalse);
    expect(
      normalizedBaseUrl('http://127.0.0.1:8787///'),
      'http://127.0.0.1:8787',
    );

    final remote = assessApiUrl('http://api.example.test:8787');
    expect(remote.valid, isTrue);
    expect(remote.local, isFalse);
    expect(remote.warnsAboutTransport, isTrue);
    expect(assessApiUrl('https://user:pass@example.test').valid, isFalse);
    expect(assessApiUrl('file:///tmp/socket').valid, isFalse);
  });

  test('redaction never returns a configured token', () {
    expect(
      redactSecret('bad secret-token request', 'secret-token'),
      'bad [REDACTED] request',
    );
  });

  test('memory settings persistence round-trips preferences', () async {
    final store = MemorySettingsStore();
    final saved = ClientSettings.defaults().copyWith(
      baseUrl: 'https://api.example.test',
      token: 'session-secret',
      timeoutSeconds: 42,
      locale: const Locale('en'),
      themeMode: ThemeMode.dark,
      configured: true,
    );
    await store.save(saved);
    final loaded = await store.load();
    expect(loaded.baseUrl, saved.baseUrl);
    expect(loaded.token, saved.token);
    expect(loaded.timeoutSeconds, 42);
    expect(loaded.locale.languageCode, 'en');
    expect(loaded.themeMode, ThemeMode.dark);
    await store.clear();
    expect((await store.load()).configured, isFalse);
  });
}
