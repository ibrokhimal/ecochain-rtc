import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Tokens of a signed-in staff member. [toString] never shows them.
@immutable
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.accessExpiresAt,
    required this.refreshToken,
    this.displayName,
  });

  final String accessToken;
  final DateTime accessExpiresAt;
  final String refreshToken;

  /// `name` (or `preferred_username`) of the ID token, when one came back.
  final String? displayName;

  /// Reads the name from an ID token's payload. The token came straight from
  /// the token endpoint over TLS, so its signature is not checked: the app
  /// only shows the name, the backend decides access.
  static String? nameFromIdToken(String? idToken) {
    final parts = idToken?.split('.');
    if (parts == null || parts.length != 3) return null;
    try {
      final claims = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (claims is! Map<String, dynamic>) return null;
      for (final key in ['name', 'preferred_username']) {
        final value = claims[key];
        if (value is String && value.trim().isNotEmpty) return value.trim();
      }
    } on FormatException {
      return null;
    }
    return null;
  }

  @override
  String toString() => 'AuthTokens(expires: $accessExpiresAt, name: $displayName)';
}
