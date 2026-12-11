import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/data/oidc_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_oidc_server.dart';

Matcher failsWith(AuthErrorCode code) => throwsA(isA<AuthFailure>().having((e) => e.code, 'code', code));

void main() {
  late FakeOidcServer server;
  late List<Uri> opened;

  /// What the "browser" does with the login page: by default it logs in and
  /// follows the redirect with the given code.
  late Future<void> Function(Uri authUrl) browser;

  OidcClient client() => OidcClient(
    issuer: server.issuer,
    clientId: 'ecochain-meet',
    dio: Dio(),
    openBrowser: (url) async {
      opened.add(url);
      unawaited(browser(url));
      return true;
    },
  );

  Future<HttpClientResponse> visit(Uri url) async {
    final http = HttpClient();
    try {
      final response = await (await http.getUrl(url)).close();
      await response.drain<void>();
      return response;
    } finally {
      http.close();
    }
  }

  Uri callback(Uri authUrl, Map<String, String> params) =>
      Uri.parse(authUrl.queryParameters['redirect_uri']!).replace(queryParameters: params);

  setUp(() async {
    server = await FakeOidcServer.start();
    opened = [];
    browser = (url) async {
      await visit(callback(url, {'code': 'the-code', 'state': url.queryParameters['state']!}));
    };
  });

  tearDown(() => server.close());

  test('signIn sends PKCE S256 and exchanges the code', () async {
    final tokens = await client().signIn();

    final auth = opened.single;
    expect(auth.path, '${server.issuer.path}/protocol/openid-connect/auth');
    final query = auth.queryParameters;
    expect(query['response_type'], 'code');
    expect(query['client_id'], 'ecochain-meet');
    expect(query['scope'], 'openid profile email');
    expect(query['code_challenge_method'], 'S256');
    expect(query['state']!.length, greaterThanOrEqualTo(43));
    expect(query['redirect_uri'], startsWith('http://127.0.0.1:'));

    final form = server.tokenRequests.single;
    expect(form['grant_type'], 'authorization_code');
    expect(form['code'], 'the-code');
    expect(form['client_id'], 'ecochain-meet');
    expect(form['redirect_uri'], query['redirect_uri']);
    final verifier = form['code_verifier']!;
    expect(verifier.length, greaterThanOrEqualTo(43));
    final challenge = base64Url.encode(sha256.convert(ascii.encode(verifier)).bytes).replaceAll('=', '');
    expect(query['code_challenge'], challenge);

    expect(tokens.accessToken, 'access-1');
    expect(tokens.refreshToken, 'refresh-1');
    expect(tokens.displayName, 'Aziza Karimova');
    expect(tokens.accessExpiresAt.difference(DateTime.now()).inSeconds, closeTo(600, 5));
  });

  test('the callback port is closed after signIn', () async {
    await client().signIn();
    final redirect = Uri.parse(opened.single.queryParameters['redirect_uri']!);
    await expectLater(visit(redirect), throwsA(isA<SocketException>()));
  });

  test('signIn rejects a discovery document with another issuer', () async {
    server.advertisedIssuer = 'https://evil.example/realms/test';
    await expectLater(client().signIn(), failsWith(AuthErrorCode.invalidResponse));
    expect(opened, isEmpty);
  });

  test('error=access_denied in the callback is denied', () async {
    browser = (url) async {
      await visit(callback(url, {'error': 'access_denied', 'state': url.queryParameters['state']!}));
    };
    await expectLater(client().signIn(), failsWith(AuthErrorCode.denied));
    expect(server.tokenRequests, isEmpty);
  });

  test('cancel ends the wait and closes the port', () async {
    browser = (_) async {};
    final cancel = Completer<void>();
    final signIn = client().signIn(cancel: cancel.future);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    cancel.complete();
    await expectLater(signIn, failsWith(AuthErrorCode.cancelled));
    final redirect = Uri.parse(opened.single.queryParameters['redirect_uri']!);
    await expectLater(visit(redirect), throwsA(isA<SocketException>()));
  });

  test('no callback in time is timedOut', () async {
    browser = (_) async {};
    await expectLater(
      client().signIn(timeout: const Duration(milliseconds: 100)),
      failsWith(AuthErrorCode.timedOut),
    );
  });

  test('a browser that cannot open is unavailable', () async {
    final noBrowser = OidcClient(
      issuer: server.issuer,
      clientId: 'ecochain-meet',
      dio: Dio(),
      openBrowser: (_) async => false,
    );
    await expectLater(noBrowser.signIn(), failsWith(AuthErrorCode.unavailable));
  });

  test('refresh posts grant_type=refresh_token and keeps the old refresh token if none comes back', () async {
    server.tokenReplies = [(200, FakeOidcServer.tokens(access: 'access-2', refresh: null, name: null))];

    final tokens = await client().refresh('refresh-1');

    expect(server.tokenRequests.single, {
      'grant_type': 'refresh_token',
      'refresh_token': 'refresh-1',
      'client_id': 'ecochain-meet',
    });
    expect(tokens.accessToken, 'access-2');
    expect(tokens.refreshToken, 'refresh-1');
    expect(tokens.displayName, isNull);
  });

  test('invalid_grant on refresh is invalidGrant', () async {
    server.tokenReplies = [
      (400, {'error': 'invalid_grant', 'error_description': 'Session not active'}),
    ];
    await expectLater(client().refresh('old'), failsWith(AuthErrorCode.invalidGrant));
  });

  test('a server error on refresh is unavailable', () async {
    server.tokenReplies = [
      (502, {'error': 'bad gateway'}),
    ];
    await expectLater(client().refresh('old'), failsWith(AuthErrorCode.unavailable));
  });

  test('no connection is unavailable', () async {
    final issuer = server.issuer;
    await server.close();
    final offline = OidcClient(issuer: issuer, clientId: 'ecochain-meet', dio: Dio(), openBrowser: (_) async => true);
    await expectLater(offline.refresh('old'), failsWith(AuthErrorCode.unavailable));
  });

  test('signOut posts client_id and refresh_token to the end session endpoint', () async {
    await client().signOut('refresh-1');
    expect(server.logoutRequests.single, {'client_id': 'ecochain-meet', 'refresh_token': 'refresh-1'});
  });

  test('tokens have no secrets in toString', () async {
    final text = '${await client().signIn()}';
    expect(text, isNot(contains('access-1')));
    expect(text, isNot(contains('refresh-1')));
  });
}
