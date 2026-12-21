import 'dart:async';

import 'package:ecochain_meet_app/core/storage/storage.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_tokens.dart';
import 'package:ecochain_meet_app/features/auth/data/oidc_client.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/storage/auth.dart';
import 'package:ecochain_meet_app/storage/last_meeting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AuthTokens tokens({
  String access = 'a1',
  String refresh = 'r1',
  Duration life = const Duration(minutes: 10),
  String? name = 'Aziza',
}) => AuthTokens(
  accessToken: access,
  accessExpiresAt: DateTime.now().add(life),
  refreshToken: refresh,
  displayName: name,
);

class FakeOidc implements OidcClient {
  @override
  final issuer = Uri.parse('https://id.example/realms/x');
  @override
  final clientId = 'ecochain-meet';

  Future<AuthTokens> Function({Future<void>? cancel}) onSignIn = ({cancel}) async => tokens();
  Future<AuthTokens> Function(String refreshToken) onRefresh = (_) async => tokens(access: 'a2', refresh: 'r2');
  Future<void> Function(String refreshToken) onSignOut = (_) async {};

  final refreshed = <String>[];
  final signedOut = <String>[];

  @override
  Future<AuthTokens> signIn({Duration timeout = const Duration(minutes: 5), Future<void>? cancel}) =>
      onSignIn(cancel: cancel);

  @override
  Future<AuthTokens> refresh(String refreshToken) {
    refreshed.add(refreshToken);
    return onRefresh(refreshToken);
  }

  @override
  Future<void> signOut(String refreshToken) {
    signedOut.add(refreshToken);
    return onSignOut(refreshToken);
  }
}

void main() {
  late FakeOidc oidc;
  late ProviderContainer container;

  Future<AuthService> start({String? savedRefreshToken}) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      if (savedRefreshToken != null) 'auth.refresh_token': '"$savedRefreshToken"',
    });
    await StorageBox.init(await SharedPreferences.getInstance(), const FlutterSecureStorage());
    container = ProviderContainer(overrides: [oidcClientProvider.overrideWithValue(oidc)]);
    addTearDown(container.dispose);
    return container.read(authServiceProvider);
  }

  String? saved() => container.read(authProvider).refreshToken;

  setUp(() {
    oidc = FakeOidc();
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('signIn stores only the refresh token and becomes SignedIn with the display name', () async {
    final auth = await start();
    await auth.signIn();

    expect(auth.status, isA<SignedIn>().having((s) => s.displayName, 'displayName', 'Aziza'));
    expect(saved(), 'r1');
    expect(await auth.validAccessToken(), 'a1');
    expect(oidc.refreshed, isEmpty);
  });

  test('validAccessToken refreshes once for parallel callers when 30 s or less remain', () async {
    oidc.onSignIn = ({cancel}) async => tokens(life: const Duration(seconds: 20));
    final gate = Completer<AuthTokens>();
    oidc.onRefresh = (_) => gate.future;
    final auth = await start();
    await auth.signIn();

    final first = auth.validAccessToken();
    final second = auth.validAccessToken();
    gate.complete(tokens(access: 'a2', refresh: 'r2'));

    expect(await first, 'a2');
    expect(await second, 'a2');
    expect(oidc.refreshed, ['r1']);
    expect(saved(), 'r2');
  });

  test('invalid_grant on refresh clears storage and becomes SignedOut(expired: true)', () async {
    oidc.onSignIn = ({cancel}) async => tokens(life: Duration.zero);
    oidc.onRefresh = (_) async => throw const AuthFailure(AuthErrorCode.invalidGrant);
    final auth = await start();
    await auth.signIn();

    expect(await auth.validAccessToken(), isNull);
    expect(auth.status, isA<SignedOut>().having((s) => s.expired, 'expired', isTrue));
    expect(saved(), isNull);
  });

  test('unavailable on refresh keeps the refresh token, returns null and does not mark the session expired', () async {
    oidc.onSignIn = ({cancel}) async => tokens(life: Duration.zero);
    oidc.onRefresh = (_) async => throw const AuthFailure(AuthErrorCode.unavailable);
    final auth = await start();
    await auth.signIn();

    expect(await auth.validAccessToken(), isNull);
    expect(auth.status, isA<SignedIn>());
    expect(saved(), 'r1');
  });

  test('init restores from a stored refresh token', () async {
    final gate = Completer<AuthTokens>();
    oidc.onRefresh = (_) => gate.future;
    final auth = await start(savedRefreshToken: 'saved');
    await auth.init();
    expect(auth.status, isA<SigningIn>());
    gate.complete(tokens(access: 'a2', refresh: 'r2'));

    expect(await auth.validAccessToken(), 'a2');
    expect(auth.status, isA<SignedIn>().having((s) => s.displayName, 'displayName', 'Aziza'));
    expect(oidc.refreshed, ['saved']);
    expect(saved(), 'r2');
  });

  test('init offline keeps the staff login and retries on the next call', () async {
    var online = false;
    oidc.onRefresh = (_) async {
      if (!online) throw const AuthFailure(AuthErrorCode.unavailable);
      return tokens(access: 'a2', refresh: 'r2');
    };
    final auth = await start(savedRefreshToken: 'saved');
    await auth.init();
    await pumpEventQueue();

    expect(auth.status, isA<SignedIn>().having((s) => s.displayName, 'displayName', isNull));
    expect(saved(), 'saved');

    online = true;
    expect(await auth.validAccessToken(), 'a2');
    expect(auth.status, isA<SignedIn>().having((s) => s.displayName, 'displayName', 'Aziza'));
  });

  test('restoring a saved login is marked so the bar offers no cancel', () async {
    final gate = Completer<AuthTokens>();
    oidc.onRefresh = (_) => gate.future;
    final auth = await start(savedRefreshToken: 'saved');
    await auth.init();
    expect(auth.status, isA<SigningIn>().having((s) => s.restoring, 'restoring', isTrue));
    gate.complete(tokens());
    await pumpEventQueue();
  });

  test('signOut during a refresh does not bring the login back', () async {
    oidc.onSignIn = ({cancel}) async => tokens(life: Duration.zero);
    final gate = Completer<AuthTokens>();
    oidc.onRefresh = (_) => gate.future;
    final auth = await start();
    await auth.signIn();

    final pending = auth.validAccessToken();
    await auth.signOut();
    expect(await auth.validAccessToken(), isNull, reason: 'no token right after sign-out');
    gate.complete(tokens(access: 'late', refresh: 'late-refresh'));

    expect(await pending, isNull);
    expect(auth.status, isA<SignedOut>());
    expect(saved(), isNull);
  });

  test('a refresh of the old session does not overwrite a new sign-in', () async {
    oidc.onSignIn = ({cancel}) async => tokens(life: Duration.zero);
    final gate = Completer<AuthTokens>();
    oidc.onRefresh = (_) => gate.future;
    final auth = await start();
    await auth.signIn();
    final pending = auth.validAccessToken();

    await auth.signOut();
    oidc.onSignIn = ({cancel}) async => tokens(access: 'new', refresh: 'new-refresh');
    await auth.signIn();
    gate.complete(tokens(access: 'old', refresh: 'old-refresh'));
    await pending;

    expect(saved(), 'new-refresh');
    expect(await auth.validAccessToken(), 'new');
  });

  test('init finds a refresh token the bulk keychain read missed', () async {
    // macOS login keychain: readAll fails (-50), so StorageBox starts empty
    // while the item is there.
    final auth = await start();
    await const FlutterSecureStorage().write(key: 'auth.refresh_token', value: '"saved"');
    expect(saved(), isNull);

    await auth.init();

    expect(await auth.validAccessToken(), 'a2');
    expect(oidc.refreshed, ['saved']);
  });

  test('init without a token stays SignedOut', () async {
    final auth = await start();
    await auth.init();
    expect(auth.status, isA<SignedOut>());
    expect(oidc.refreshed, isEmpty);
  });

  test('init does nothing off the desktop', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    final auth = await start(savedRefreshToken: 'saved');
    await auth.init();
    expect(auth.status, isA<SignedOut>());
    expect(oidc.refreshed, isEmpty);
  });

  test('signOut clears local state even if the server call fails', () async {
    oidc.onSignOut = (_) async => throw const AuthFailure(AuthErrorCode.unavailable);
    final auth = await start();
    await auth.signIn();

    await auth.signOut();

    expect(auth.status, isA<SignedOut>());
    expect(saved(), isNull);
    expect(await auth.validAccessToken(), isNull);
    expect(oidc.signedOut, ['r1']);
  });

  test('signOut forgets the last meeting link', () async {
    final auth = await start();
    await auth.signIn();
    container.read(lastMeetingProvider.notifier)
      ..setLink('https://meet.ecochain.uz/j/k7Qm2xV9pR4tLw8sZn3bYc')
      ..setJoinedAt(DateTime.now());

    await auth.signOut();

    expect(container.read(lastMeetingProvider).link, isNull);
  });

  test('cancelSignIn returns to SignedOut without error', () async {
    oidc.onSignIn = ({cancel}) async {
      await cancel;
      throw const AuthFailure(AuthErrorCode.cancelled);
    };
    final auth = await start();
    final signIn = auth.signIn();
    expect(auth.status, isA<SigningIn>());

    auth.cancelSignIn();

    await signIn;
    expect(auth.status, isA<SignedOut>().having((s) => s.expired, 'expired', isFalse));
  });

  test('a login system that does not answer is reported to the caller', () async {
    oidc.onSignIn = ({cancel}) async => throw const AuthFailure(AuthErrorCode.unavailable);
    final auth = await start();
    await expectLater(auth.signIn(), throwsA(isA<AuthFailure>()));
    expect(auth.status, isA<SignedOut>());
  });

  test('authStatusProvider follows the service', () async {
    final auth = await start();
    final seen = <AuthStatus>[];
    container.listen(authStatusProvider, (_, next) => seen.add(next), fireImmediately: true);

    await auth.signIn();
    await pumpEventQueue();

    expect(seen.first, isA<SignedOut>());
    expect(seen.last, isA<SignedIn>());
  });
}
