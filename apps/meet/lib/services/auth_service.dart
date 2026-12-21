import 'dart:async';
import 'dart:convert';

import 'package:ecochain_meet_app/core/logging/app_logger.dart';
import 'package:ecochain_meet_app/core/storage/secure_storage.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_tokens.dart';
import 'package:ecochain_meet_app/features/auth/data/oidc_client.dart';
import 'package:ecochain_meet_app/storage/auth.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'auth_service.g.dart';

/// Where the staff login stands.
sealed class AuthStatus {
  const AuthStatus();
}

final class SignedOut extends AuthStatus {
  /// [expired]: the login system ended the session; the user should sign in again.
  const SignedOut({this.expired = false});

  final bool expired;
}

/// Waiting for the browser, or restoring a saved login.
final class SigningIn extends AuthStatus {
  /// [restoring]: a saved login is being renewed at start; nothing to cancel.
  const SigningIn({this.restoring = false});

  final bool restoring;
}

final class SignedIn extends AuthStatus {
  const SignedIn({this.displayName});

  /// From the ID token; `null` when the login system sent none.
  final String? displayName;
}

/// The one staff login of the app (desktop only). The refresh token is kept in
/// secure storage, the access token only in memory.
class AuthService extends ChangeNotifier {
  AuthService(this._ref);

  final Ref _ref;

  /// Refresh this long before the access token expires.
  static const _margin = Duration(seconds: 30);

  /// Login opens a local port and the system browser: desktop apps only.
  static bool get isSupported =>
      !kIsWeb &&
      const {TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux}.contains(defaultTargetPlatform);

  AuthStatus _status = const SignedOut();
  AuthTokens? _tokens;
  Future<AuthTokens?>? _refreshing;
  Completer<void>? _cancel;

  /// Changes on every sign-in and sign-out; a refresh that started in another
  /// generation drops its result, so it can neither undo a sign-out nor
  /// overwrite a newer login.
  int _generation = 0;

  AuthStatus get status => _status;

  OidcClient get _oidc => _ref.read(oidcClientProvider);

  String? get _savedRefreshToken => _ref.read(authProvider).refreshToken;

  void _save(String? refreshToken) => _ref.read(authProvider.notifier).setRefreshToken(refreshToken);

  void _set(AuthStatus status) {
    _status = status;
    notifyListeners();
  }

  /// Restores a saved login in the background; never delays the first frame.
  Future<void> init() async {
    if (!isSupported) return;
    final saved = _savedRefreshToken ?? await _readRefreshTokenItem();
    if (saved == null) return;
    _set(const SigningIn(restoring: true));
    unawaited(_refresh(saved));
  }

  /// Reads the refresh token item on its own. StorageBox fills its secure
  /// cache with one bulk read, which the macOS login keychain refuses
  /// (OSStatus -50); a single item can still be read.
  Future<String?> _readRefreshTokenItem() async {
    try {
      final raw = await _ref.read(secureStorageProvider).read(key: _refreshTokenKey);
      if (raw == null) return null;
      final value = jsonDecode(raw);
      if (value is! String) return null;
      _save(value); // into StorageBox's cache, so later reads see it
      return value;
    } catch (e, st) {
      logger.handle(e, st, 'Reading the saved login failed');
      return null;
    }
  }

  /// Key of `_Auth.refreshToken` in `lib/storage/auth.dart` (`<name>.<field>`).
  static const _refreshTokenKey = 'auth.refresh_token';

  /// Opens the login page in the browser. Throws [AuthFailure] for errors the
  /// user should see; cancelling or refusing ends quietly.
  Future<void> signIn() async {
    if (_status is SigningIn) return;
    final cancel = _cancel = Completer<void>();
    final generation = ++_generation;
    _refreshing = null;
    _set(const SigningIn());
    try {
      final tokens = await _oidc.signIn(cancel: cancel.future);
      if (generation != _generation) return;
      _tokens = tokens;
      _save(tokens.refreshToken);
      _set(SignedIn(displayName: tokens.displayName));
    } on AuthFailure catch (e) {
      _set(const SignedOut());
      if (e.code != AuthErrorCode.cancelled && e.code != AuthErrorCode.denied) rethrow;
    } finally {
      if (identical(_cancel, cancel)) _cancel = null;
    }
  }

  void cancelSignIn() {
    final cancel = _cancel;
    if (cancel != null && !cancel.isCompleted) cancel.complete();
  }

  /// Forgets the login here first, then ends it at the login system.
  Future<void> signOut() async {
    final refreshToken = _tokens?.refreshToken ?? _savedRefreshToken;
    _generation++;
    _refreshing = null;
    _tokens = null;
    _save(null);
    _set(const SignedOut());
    try {
      if (refreshToken != null) await _oidc.signOut(refreshToken);
    } on AuthFailure catch (e) {
      logger.warning('logout at the login system failed: ${e.code.name}');
    } finally {
      // The link of a staff meeting must not stay behind for the next user.
      // Last and best effort: it never stops the logout above.
      try {
        await _ref.read(lastMeetingProvider.notifier).clear();
      } catch (e, st) {
        logger.warning('could not forget the last meeting', e, st);
      }
    }
  }

  /// An access token valid for at least 30 s more, or `null` when signed out
  /// or the login system cannot be reached. Parallel callers share one refresh.
  Future<String?> validAccessToken() async {
    if (_status is SignedOut) return null;
    final tokens = _tokens;
    if (tokens != null && tokens.accessExpiresAt.isAfter(DateTime.now().add(_margin))) return tokens.accessToken;
    final pending = _refreshing;
    if (pending != null) return (await pending)?.accessToken;
    final refreshToken = tokens?.refreshToken ?? _savedRefreshToken;
    if (refreshToken == null) return null;
    return (await _refresh(refreshToken))?.accessToken;
  }

  Future<AuthTokens?> _refresh(String refreshToken) {
    final pending = _refreshing;
    if (pending != null) return pending;
    final generation = _generation;
    late final Future<AuthTokens?> started;
    started = _doRefresh(refreshToken, generation).whenComplete(() {
      if (identical(_refreshing, started)) _refreshing = null;
    });
    return _refreshing = started;
  }

  Future<AuthTokens?> _doRefresh(String refreshToken, int generation) async {
    try {
      final tokens = await _oidc.refresh(refreshToken);
      if (generation != _generation) return null;
      final previous = _status;
      _tokens = tokens;
      _save(tokens.refreshToken);
      _set(SignedIn(displayName: tokens.displayName ?? (previous is SignedIn ? previous.displayName : null)));
      return tokens;
    } on AuthFailure catch (e) {
      if (generation != _generation) return null;
      if (e.code == AuthErrorCode.invalidGrant) {
        _tokens = null;
        _save(null);
        _set(const SignedOut(expired: true));
      } else if (_status case SigningIn(restoring: true)) {
        // Restoring at start without a connection: stay signed in with the
        // saved token; the next call that needs a token tries again.
        _set(const SignedIn());
      }
      return null;
    }
  }
}

@Riverpod(keepAlive: true)
AuthService authService(Ref ref) {
  final service = AuthService(ref);
  ref.onDispose(service.dispose);
  return service;
}

/// [AuthService.status] for widgets.
@riverpod
AuthStatus authStatus(Ref ref) {
  final service = ref.watch(authServiceProvider);
  void changed() => ref.invalidateSelf();
  service.addListener(changed);
  ref.onDispose(() => service.removeListener(changed));
  return service.status;
}
