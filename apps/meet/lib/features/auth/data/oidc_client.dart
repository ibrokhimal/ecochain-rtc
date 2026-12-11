import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:ecochain_meet_app/config/env.dart';
import 'package:ecochain_meet_app/core/logging/app_logger.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_tokens.dart';
import 'package:ecochain_meet_app/features/auth/data/loopback_receiver.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'oidc_client.g.dart';

/// OIDC authorization code flow with PKCE for a desktop app (RFC 8252): the
/// login page opens in the system browser, so the app never sees a password.
class OidcClient {
  OidcClient({
    required this.issuer,
    required this.clientId,
    required this._dio,
    required this._openBrowser,
    Future<LoopbackReceiver> Function()? startReceiver,
  }) : _startReceiver = startReceiver ?? LoopbackReceiver.start;

  final Uri issuer;
  final String clientId;
  final Dio _dio;
  final Future<bool> Function(Uri url) _openBrowser;
  final Future<LoopbackReceiver> Function() _startReceiver;

  Future<_Endpoints>? _endpoints;

  static const _scope = 'openid profile email';

  /// Opens the login page and waits for the browser to come back.
  Future<AuthTokens> signIn({Duration timeout = const Duration(minutes: 5), Future<void>? cancel}) async {
    final endpoints = await _discover();
    final receiver = await _startReceiver();
    try {
      final verifier = _random();
      final state = _random();
      final redirectUri = receiver.redirectUri.toString();
      final url = endpoints.authorization.replace(
        queryParameters: {
          ...endpoints.authorization.queryParameters,
          'response_type': 'code',
          'client_id': clientId,
          'redirect_uri': redirectUri,
          'scope': _scope,
          'state': state,
          'code_challenge': _base64Url(sha256.convert(ascii.encode(verifier)).bytes),
          'code_challenge_method': 'S256',
        },
      );
      if (!await _openBrowser(url)) throw const AuthFailure(AuthErrorCode.unavailable);
      final params = await receiver.waitForCallback(state: state, timeout: timeout, cancel: cancel);
      if (params['error'] != null) {
        logger.info('login: the login system answered ${params['error']}');
        throw const AuthFailure(AuthErrorCode.denied);
      }
      final code = params['code'];
      if (code == null || code.isEmpty) throw const AuthFailure(AuthErrorCode.invalidResponse);
      return await _token(endpoints, {
        'grant_type': 'authorization_code',
        'code': code,
        'redirect_uri': redirectUri,
        'code_verifier': verifier,
        'client_id': clientId,
      });
    } finally {
      await receiver.close();
    }
  }

  /// New tokens for [refreshToken]; keeps it when the answer has none.
  Future<AuthTokens> refresh(String refreshToken) async => _token(await _discover(), {
    'grant_type': 'refresh_token',
    'refresh_token': refreshToken,
    'client_id': clientId,
  }, previousRefreshToken: refreshToken);

  /// Ends the session at the login system, without a browser.
  Future<void> signOut(String refreshToken) async {
    final endpoints = await _discover();
    final logout = endpoints.endSession;
    if (logout == null) return;
    await _post(logout, {'client_id': clientId, 'refresh_token': refreshToken});
  }

  Future<AuthTokens> _token(_Endpoints endpoints, Map<String, String> form, {String? previousRefreshToken}) async {
    final data = await _post(endpoints.token, form);
    final access = data['access_token'];
    final expiresIn = data['expires_in'];
    final refresh = data['refresh_token'] ?? previousRefreshToken;
    if (access is! String || access.isEmpty || expiresIn is! num || refresh is! String) {
      throw const AuthFailure(AuthErrorCode.invalidResponse);
    }
    return AuthTokens(
      accessToken: access,
      accessExpiresAt: DateTime.now().add(Duration(seconds: expiresIn.toInt())),
      refreshToken: refresh,
      displayName: AuthTokens.nameFromIdToken(data['id_token'] as String?),
    );
  }

  /// A form POST; errors become [AuthFailure] without the body in any log.
  Future<Map<String, dynamic>> _post(Uri url, Map<String, String> form) async {
    try {
      final response = await _dio.postUri<Object?>(
        url,
        data: form,
        options: Options(contentType: Headers.formUrlEncodedContentType, responseType: ResponseType.json),
      );
      final data = response.data;
      if (data == null || data == '') return const {};
      if (data is! Map<String, dynamic>) throw const AuthFailure(AuthErrorCode.invalidResponse);
      return data;
    } on DioException catch (e) {
      throw _failure(e, url);
    }
  }

  Future<_Endpoints> _discover() => _endpoints ??= _load().catchError((Object e) {
    _endpoints = null;
    throw e;
  });

  Future<_Endpoints> _load() async {
    final url = issuer.replace(path: '${issuer.path}/.well-known/openid-configuration');
    final Object? data;
    try {
      data = (await _dio.getUri<Object?>(url, options: Options(responseType: ResponseType.json))).data;
    } on DioException catch (e) {
      throw _failure(e, url);
    }
    if (data is! Map<String, dynamic> || data['issuer'] != issuer.toString()) {
      logger.warning('login: discovery of $issuer names another issuer or is broken');
      throw const AuthFailure(AuthErrorCode.invalidResponse);
    }
    final doc = data;
    Uri? uri(String key) => doc[key] is String ? Uri.tryParse(doc[key] as String) : null;
    final authorization = uri('authorization_endpoint');
    final token = uri('token_endpoint');
    if (authorization == null || token == null) throw const AuthFailure(AuthErrorCode.invalidResponse);
    return _Endpoints(authorization: authorization, token: token, endSession: uri('end_session_endpoint'));
  }

  static AuthFailure _failure(DioException e, Uri url) {
    final status = e.response?.statusCode;
    final error = switch (e.response?.data) {
      {'error': final String error} => error,
      _ => null,
    };
    logger.warning('login: ${url.path} failed, status $status, ${error ?? e.type.name}');
    if (error == 'invalid_grant') return const AuthFailure(AuthErrorCode.invalidGrant);
    if (status != null && status >= 400 && status < 500) return const AuthFailure(AuthErrorCode.denied);
    return const AuthFailure(AuthErrorCode.unavailable);
  }

  static final _secure = Random.secure();

  /// 32 random bytes in base64url: 43 characters.
  static String _random() => _base64Url(List.generate(32, (_) => _secure.nextInt(256)));

  static String _base64Url(List<int> bytes) => base64Url.encode(bytes).replaceAll('=', '');
}

class _Endpoints {
  const _Endpoints({required this.authorization, required this.token, required this.endSession});

  final Uri authorization;
  final Uri token;
  final Uri? endSession;
}

/// The staff login of this build (`OIDC_ISSUER`, `OIDC_CLIENT_ID`).
@Riverpod(keepAlive: true)
OidcClient oidcClient(Ref ref) => OidcClient(
  issuer: Uri.parse(Env.oidcIssuer),
  clientId: Env.oidcClientId,
  // Not `dioProvider`: its interceptors and logger belong to the Meet API.
  dio: Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      followRedirects: false,
    ),
  ),
  openBrowser: (url) => launchUrl(url, mode: LaunchMode.externalApplication),
);
