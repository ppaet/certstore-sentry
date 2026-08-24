// ignore_for_file: prefer_initializing_formals

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'connection_security.dart';

class ClientSettings {
  const ClientSettings({
    required this.baseUrl,
    required this.token,
    required this.timeoutSeconds,
    required this.locale,
    required this.themeMode,
    required this.configured,
  });

  factory ClientSettings.defaults() => const ClientSettings(
    baseUrl: 'http://127.0.0.1:8787',
    token: '',
    timeoutSeconds: 15,
    locale: Locale('zh'),
    themeMode: ThemeMode.system,
    configured: false,
  );

  final String baseUrl;
  final String token;
  final int timeoutSeconds;
  final Locale locale;
  final ThemeMode themeMode;
  final bool configured;

  ClientSettings copyWith({
    String? baseUrl,
    String? token,
    int? timeoutSeconds,
    Locale? locale,
    ThemeMode? themeMode,
    bool? configured,
  }) => ClientSettings(
    baseUrl: baseUrl ?? this.baseUrl,
    token: token ?? this.token,
    timeoutSeconds: timeoutSeconds ?? this.timeoutSeconds,
    locale: locale ?? this.locale,
    themeMode: themeMode ?? this.themeMode,
    configured: configured ?? this.configured,
  );
}

abstract interface class SettingsStore {
  Future<ClientSettings> load();
  Future<void> save(ClientSettings settings);
  Future<void> clear();
}

class SettingsRepository implements SettingsStore {
  SettingsRepository({
    FlutterSecureStorage secureStorage = const FlutterSecureStorage(),
  }) : _secureStorage = secureStorage;

  static const _baseUrl = 'api_base_url';
  static const _timeout = 'request_timeout';
  static const _locale = 'locale';
  static const _theme = 'theme';
  static const _configured = 'configured';
  static const _token = 'api_token';

  final FlutterSecureStorage _secureStorage;
  String _webSessionToken = '';

  @override
  Future<ClientSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    final defaults = ClientSettings.defaults();
    final token = kIsWeb
        ? _webSessionToken
        : await _secureStorage.read(key: _token) ?? '';
    final themeName = prefs.getString(_theme);
    final theme = ThemeMode.values.where((item) => item.name == themeName);
    return ClientSettings(
      baseUrl: normalizedBaseUrl(prefs.getString(_baseUrl) ?? defaults.baseUrl),
      token: token,
      timeoutSeconds: (prefs.getInt(_timeout) ?? defaults.timeoutSeconds).clamp(
        3,
        120,
      ),
      locale: Locale(prefs.getString(_locale) ?? defaults.locale.languageCode),
      themeMode: theme.isEmpty ? defaults.themeMode : theme.first,
      configured: prefs.getBool(_configured) ?? false,
    );
  }

  @override
  Future<void> save(ClientSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrl, normalizedBaseUrl(settings.baseUrl));
    await prefs.setInt(_timeout, settings.timeoutSeconds.clamp(3, 120));
    await prefs.setString(_locale, settings.locale.languageCode);
    await prefs.setString(_theme, settings.themeMode.name);
    await prefs.setBool(_configured, settings.configured);
    if (kIsWeb) {
      // Web tokens intentionally remain session-only and are never persisted.
      _webSessionToken = settings.token;
    } else if (settings.token.isEmpty) {
      await _secureStorage.delete(key: _token);
    } else {
      await _secureStorage.write(key: _token, value: settings.token);
    }
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _webSessionToken = '';
    if (!kIsWeb) await _secureStorage.delete(key: _token);
  }
}

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore([ClientSettings? initial])
    : value = initial ?? ClientSettings.defaults();

  ClientSettings value;

  @override
  Future<ClientSettings> load() async => value;

  @override
  Future<void> save(ClientSettings settings) async => value = settings;

  @override
  Future<void> clear() async => value = ClientSettings.defaults();
}
