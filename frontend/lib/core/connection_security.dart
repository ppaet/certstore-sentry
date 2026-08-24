class ConnectionAssessment {
  const ConnectionAssessment({
    required this.valid,
    required this.local,
    required this.secure,
    this.message,
  });

  final bool valid;
  final bool local;
  final bool secure;
  final String? message;
  bool get warnsAboutTransport => valid && !local && !secure;
}

ConnectionAssessment assessApiUrl(String input) {
  final uri = Uri.tryParse(input.trim());
  if (uri == null ||
      !uri.hasScheme ||
      !uri.hasAuthority ||
      (uri.scheme != 'http' && uri.scheme != 'https') ||
      uri.userInfo.isNotEmpty ||
      uri.query.isNotEmpty ||
      uri.fragment.isNotEmpty) {
    return const ConnectionAssessment(
      valid: false,
      local: false,
      secure: false,
      message: 'Enter an HTTP or HTTPS base URL without credentials or query.',
    );
  }
  final host = uri.host.toLowerCase();
  final local =
      host == 'localhost' ||
      host == '127.0.0.1' ||
      host == '::1' ||
      host.endsWith('.localhost');
  return ConnectionAssessment(
    valid: true,
    local: local,
    secure: uri.scheme == 'https',
  );
}

String normalizedBaseUrl(String input) {
  var value = input.trim();
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

String redactSecret(String message, String secret) {
  if (secret.isEmpty) return message;
  return message.replaceAll(secret, '[REDACTED]');
}
