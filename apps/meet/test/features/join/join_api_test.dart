import 'dart:convert';
import 'dart:io';

import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/data/platform/join_platform.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_backend.dart';

Matcher failsWith(JoinErrorCode code) => throwsA(isA<JoinFailure>().having((e) => e.code, 'code', code));

void main() {
  late FakeBackend backend;
  late JoinApi api;

  setUp(() {
    backend = FakeBackend();
    api = JoinApi(MeetServer.tryParse('meet.acme.uz:8443')!, adapter: backend);
  });

  test('join posts the code and name to the server of the link', () async {
    final joined = await api.join(code: code, name: 'Aziz');

    final request = backend.requests.single;
    expect(request.method, 'POST');
    expect(request.uri, Uri.parse('https://meet.acme.uz:8443/api/meetings/join'));
    expect(request.data, {'code': code, 'name': 'Aziz'});
    expect(request.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
    expect(joined.meeting.title, 'Haftalik yig‘ilish');
    expect(joined.rtc.url, Uri.parse('wss://rtc2.ecochain.uz/v1/rtc'));
    expect(joined.rtc.token, 'first-token');
    expect(joined.rejoinKey, 'secret-rejoin-key');
  });

  test('secrets are not part of toString', () async {
    final text = '${await api.join(code: code, name: 'Aziz')}';
    expect(text, isNot(contains('first-token')));
    expect(text, isNot(contains('secret-rejoin-key')));
  });

  test('refreshToken posts the rejoin key to the same server', () async {
    backend.replies = [
      FakeBackend.ok({'token': 'second-token', 'expires_at': 1796900900}),
    ];
    expect(await api.refreshToken('secret-rejoin-key'), 'second-token');
    final request = backend.requests.single;
    expect(request.uri, Uri.parse('https://meet.acme.uz:8443/api/meetings/token'));
    expect(request.data, {'rejoin_key': 'secret-rejoin-key'});
  });

  group('staff', () {
    late JoinApi staff;
    setUp(() {
      staff = JoinApi(
        MeetServer.tryParse('meet.acme.uz:8443')!,
        adapter: backend,
        accessToken: () async => 'staff-token',
      );
    });

    test('join with a token sends Authorization and no name', () async {
      await staff.join(code: code, name: 'Ignored');
      final request = backend.requests.single;
      expect(request.headers['Authorization'], 'Bearer staff-token');
      expect(request.data, {'code': code});
    });

    test('token refresh sends Authorization too', () async {
      backend.replies = [
        FakeBackend.ok({'token': 'second-token', 'expires_at': 1796900900}),
      ];
      await staff.refreshToken('secret-rejoin-key');
      expect(backend.requests.single.headers['Authorization'], 'Bearer staff-token');
    });

    test('without a token it joins as a guest with the name', () async {
      final signedOut = JoinApi(
        MeetServer.tryParse('meet.acme.uz:8443')!,
        adapter: backend,
        accessToken: () async => null,
      );
      await signedOut.join(code: code, name: 'Aziz');
      expect(backend.requests.single.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
      expect(backend.requests.single.data, {'code': code, 'name': 'Aziz'});
    });

    test('createMeeting posts the title and flags with the token', () async {
      backend.replies = [
        (201, {'id': 'mt_1', 'url': 'https://meet.acme.uz:8443/j/$code'}, const <String, String>{}),
      ];
      final created = await staff.createMeeting(title: 'Sinov', guestsAllowed: true, lobbyEnabled: false);
      final request = backend.requests.single;
      expect(request.uri, Uri.parse('https://meet.acme.uz:8443/api/meetings'));
      expect(request.headers['Authorization'], 'Bearer staff-token');
      expect(request.data, {'title': 'Sinov', 'guests_allowed': true, 'lobby_enabled': false});
      expect(created.id, 'mt_1');
      expect(created.link.code, code);
      expect(created.link.server.authority, 'meet.acme.uz:8443');
    });

    test('createMeeting with a link that is not a meeting link is unknown', () async {
      backend.replies = [
        (201, {'id': 'mt_1', 'url': 'javascript:alert(1)'}, const <String, String>{}),
      ];
      await expectLater(
        staff.createMeeting(title: 'Sinov', guestsAllowed: true, lobbyEnabled: false),
        failsWith(JoinErrorCode.unknown),
      );
    });

    test('createMeeting without a token is loginRequired and sends nothing', () async {
      final signedOut = JoinApi(
        MeetServer.tryParse('meet.acme.uz:8443')!,
        adapter: backend,
        accessToken: () async => null,
      );
      await expectLater(
        signedOut.createMeeting(title: 'Sinov', guestsAllowed: true, lobbyEnabled: false),
        failsWith(JoinErrorCode.loginRequired),
      );
      expect(backend.requests, isEmpty);
    });

    test('without a token and without a name nothing is sent', () async {
      final signedOut = JoinApi(
        MeetServer.tryParse('meet.acme.uz:8443')!,
        adapter: backend,
        accessToken: () async => null,
      );
      await expectLater(signedOut.join(code: code), failsWith(JoinErrorCode.nameRequired));
      expect(backend.requests, isEmpty);
    });
  });

  for (final (status, wire, expected) in [
    (400, 'name_required', JoinErrorCode.nameRequired),
    (401, 'login_required', JoinErrorCode.loginRequired),
    (403, 'forbidden', JoinErrorCode.forbidden),
    (403, 'license_limit', JoinErrorCode.licenseLimit),
    (404, 'link_not_found', JoinErrorCode.linkNotFound),
    (409, 'not_started', JoinErrorCode.notStarted),
    (410, 'link_expired', JoinErrorCode.linkExpired),
    (410, 'meeting_ended', JoinErrorCode.meetingEnded),
    (429, 'rate_limited', JoinErrorCode.rateLimited),
    (503, 'rtc_unavailable', JoinErrorCode.rtcUnavailable),
    (503, 'auth_unavailable', JoinErrorCode.authUnavailable),
    (400, 'bad_request', JoinErrorCode.badRequest),
    (418, 'something_new', JoinErrorCode.unknown),
  ]) {
    test('$status $wire', () async {
      backend.replies = [FakeBackend.error(status, wire)];
      await expectLater(api.join(code: code, name: 'Aziz'), failsWith(expected));
    });
  }

  test('Retry-After is read as seconds or as a date', () async {
    Future<Duration?> retryAfter(String value) async {
      backend.replies = [
        FakeBackend.error(429, 'rate_limited', headers: {'retry-after': value}),
      ];
      try {
        await api.join(code: code, name: 'Aziz');
      } on JoinFailure catch (e) {
        return e.retryAfter;
      }
      fail('did not throw');
    }

    expect(await retryAfter('7'), const Duration(seconds: 7));
    final date = HttpDate.format(DateTime.now().add(const Duration(seconds: 60)));
    expect((await retryAfter(date))!.inSeconds, inInclusiveRange(55, 60));
    expect(await retryAfter('-5'), isNull);
    expect(await retryAfter('soon'), isNull);
  });

  test('an answer that is not the documented JSON is an unknown failure', () async {
    for (final reply in [
      FakeBackend.ok('<html></html>'),
      FakeBackend.ok({'rtc': {}}),
      FakeBackend.ok([]),
    ]) {
      backend.replies = [reply];
      await expectLater(api.join(code: code, name: 'Aziz'), failsWith(JoinErrorCode.unknown));
    }
    backend.replies = [(502, '<html>Bad gateway</html>', const {})];
    await expectLater(api.join(code: code, name: 'Aziz'), failsWith(JoinErrorCode.unknown));
  });

  test('network failures', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final port = server.port;
    await server.close(force: true);
    final closed = JoinApi(_loopback(port), adapter: createJoinHttpAdapter());
    await expectLater(closed.join(code: code, name: 'Aziz'), failsWith(JoinErrorCode.connectionFailed));
  });

  for (final status in [301, 302, 303, 307, 308]) {
    test('a $status redirect is not followed', () async {
      final other = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final first = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => other.close(force: true));
      addTearDown(() => first.close(force: true));
      final leaked = <String>[];
      other.listen((request) async {
        leaked.add('${request.method} ${request.uri} ${await utf8.decodeStream(request)}');
        await request.response.close();
      });
      first.listen((request) async {
        await request.drain<void>();
        request.response
          ..statusCode = status
          ..headers.set('location', 'http://127.0.0.1:${other.port}${request.uri.path}');
        await request.response.close();
      });

      final real = JoinApi(_loopback(first.port), adapter: createJoinHttpAdapter());
      await expectLater(real.join(code: code, name: 'Aziz'), failsWith(JoinErrorCode.unknown));
      await expectLater(real.refreshToken('secret-rejoin-key'), failsWith(JoinErrorCode.unknown));
      expect(leaked, isEmpty);
    });
  }
}

MeetServer _loopback(int port) =>
    MeetServer.fromConfig(Uri.parse('http://127.0.0.1:$port'), allowInsecureLocalhost: true)!;
