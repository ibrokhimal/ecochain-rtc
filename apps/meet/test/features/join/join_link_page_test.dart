import 'package:ecochain_meet_app/app.dart';
import 'package:ecochain_meet_app/core/router/app_router.dart';
import 'package:ecochain_meet_app/core/storage/preferences.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';
import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meet_app/services/meeting_service.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/fake_auth.dart';
import 'fake_backend.dart';

/// Records the connect options instead of opening a socket.
class FakeSession extends RtcSession {
  final connects = <RtcConnectOptions>[];
  RtcException? connectError;
  RtcDisconnectReason? endReason;

  @override
  Future<void> connect(RtcConnectOptions options) async {
    connects.add(options);
    if (connectError case final error?) throw error;
  }

  @override
  RtcDisconnectReason? get disconnectReason => endReason;
}

void main() {
  late FakeBackend backend;
  late FakeSession session;

  setUp(() {
    backend = FakeBackend();
    session = FakeSession();
    // Permission request of the WebRTC plugin: denied, joining goes on.
    const webrtc = MethodChannel('FlutterWebRTC.Method');
    final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(webrtc, (_) async => throw PlatformException(code: 'denied'));
    addTearDown(() => messenger.setMockMethodCallHandler(webrtc, null));
  });

  Future<void> start(
    WidgetTester tester, {
    AppLocale locale = AppLocale.en,
    String? location,
    bool signedIn = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = (await tester.runAsync(() async {
      final prefs = await SharedPreferences.getInstance();
      await StorageBox.init(prefs, const FlutterSecureStorage());
      await LocaleSettings.setLocale(locale);
      return prefs;
    }))!;
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (location != null) {
      // What the browser address bar gives the app on start.
      tester.platformDispatcher.defaultRouteNameTestValue = location;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          joinHttpAdapterProvider.overrideWithValue(backend),
          homeServerProvider.overrideWithValue(MeetServer.tryParse('meet.ecochain.uz')),
          if (signedIn) authServiceProvider.overrideWith(SignedInAuth.new),
          meetingServiceProvider.overrideWith((ref) {
            final service = MeetingService(session: session);
            ref.onDispose(service.dispose);
            return service;
          }),
        ],
        child: TranslationProvider(child: const App()),
      ),
    );
    await tester.pumpAndSettle();
  }

  final nameField = find.byKey(const Key('join.name'));
  final joinButton = find.byKey(const Key('join.submit'));

  Future<void> join(WidgetTester tester, {String name = 'Aziz'}) async {
    await tester.enterText(nameField, name);
    await tester.tap(joinButton);
    await tester.pumpAndSettle();
  }

  Future<void> paste(WidgetTester tester, String link) async {
    await tester.enterText(find.byKey(const Key('link.field')), link);
    await tester.tap(find.byKey(const Key('link.open')));
    await tester.pumpAndSettle();
  }

  testWidgets('a guest joins by link with a name and device choice', (tester) async {
    await start(tester, location: '/j/$code');
    expect(backend.requests, isEmpty, reason: 'nothing is sent before the user joins');

    await tester.tap(find.text(t.join.camera));
    await join(tester, name: '  Aziz ');

    expect(backend.requests.single.uri, Uri.parse('https://meet.ecochain.uz/api/meetings/join'));
    expect(backend.requests.single.data, {'code': code, 'name': 'Aziz'});
    final options = session.connects.single;
    expect(options.url, Uri.parse('wss://rtc2.ecochain.uz/v1/rtc'));
    expect(options.token, 'first-token');
    expect(options.microphone, isTrue);
    expect(options.camera, isFalse);
  });

  testWidgets('signed-in staff on the home server sees no name field and joins with the token', (tester) async {
    await start(tester, location: '/j/$code', signedIn: true);
    expect(nameField, findsNothing);
    expect(find.text(t.join.asStaff(name: 'Aziza Karimova')), findsOneWidget);

    await tester.tap(joinButton);
    await tester.pumpAndSettle();

    final request = backend.requests.single;
    expect(request.headers['Authorization'], 'Bearer staff-token');
    expect(request.data, {'code': code});
  });

  testWidgets('signed-in staff joins another server as a guest', (tester) async {
    await start(tester, signedIn: true);
    await paste(tester, 'https://meet.acme.uz:8443/j/$code');
    await tester.tap(find.byKey(const Key('server.confirm')));
    await tester.pumpAndSettle();

    expect(nameField, findsOneWidget);
    await join(tester);
    final request = backend.requests.single;
    expect(request.headers.keys.map((k) => k.toLowerCase()), isNot(contains('authorization')));
    expect(request.data, {'code': code, 'name': 'Aziz'});
  });

  testWidgets('an empty name is asked for without a request', (tester) async {
    await start(tester, location: '/j/$code');
    await join(tester, name: '   ');
    expect(find.text(t.errors.required), findsOneWidget);
    expect(backend.requests, isEmpty);
  });

  testWidgets('the session refreshes its token on the server of the link', (tester) async {
    await start(tester);
    await paste(tester, 'https://meet.acme.uz:8443/j/$code');
    await tester.tap(find.byKey(const Key('server.confirm')));
    await tester.pumpAndSettle();
    await join(tester);
    final refresh = session.connects.single.tokenProvider!;

    // The call outlives the join page.
    ProviderScope.containerOf(tester.element(find.byType(App))).read(appRouterProvider).go('/');
    await tester.pumpAndSettle();

    await tester.runAsync(() async {
      backend.replies = [
        FakeBackend.ok({'token': 'second-token', 'expires_at': 1796900900}),
      ];
      expect(await refresh(), 'second-token');
      expect(backend.requests.last.uri, Uri.parse('https://meet.acme.uz:8443/api/meetings/token'));
      expect(backend.requests.last.data, {'rejoin_key': 'secret-rejoin-key'});
      expect(backend.requests.map((r) => r.uri.host).toSet(), {'meet.acme.uz'});

      Matcher rtc(RtcErrorCode code) => throwsA(isA<RtcException>().having((e) => e.code, 'code', code));
      backend.replies = [FakeBackend.error(410, 'meeting_ended')];
      await expectLater(refresh(), rtc(RtcErrorCode.roomEnded));
      backend.replies = [FakeBackend.error(403, 'forbidden')];
      await expectLater(refresh(), rtc(RtcErrorCode.forbidden));
      backend.replies = [FakeBackend.error(503, 'rtc_unavailable')];
      await expectLater(refresh(), throwsA(isNot(isA<RtcException>())), reason: 'the SDK retries these');
    });
  });

  final messages = <(int, String, String Function())>[
    (400, 'name_required', () => t.join.errors.nameRequired),
    (401, 'login_required', () => t.join.errors.loginRequired),
    (403, 'forbidden', () => t.join.errors.forbidden),
    (403, 'license_limit', () => t.join.errors.licenseLimit),
    (404, 'link_not_found', () => t.join.errors.linkNotFound),
    (409, 'not_started', () => t.join.errors.notStarted),
    (410, 'link_expired', () => t.join.errors.linkExpired),
    (410, 'meeting_ended', () => t.join.errors.meetingEnded),
    (429, 'rate_limited', () => t.join.errors.rateLimited),
    (503, 'rtc_unavailable', () => t.join.errors.rtcUnavailable),
    (400, 'something_new', () => t.join.errors.unknown),
  ];
  for (final locale in AppLocale.values) {
    testWidgets('every error code has a message (${locale.languageCode})', (tester) async {
      await start(tester, locale: locale, location: '/j/$code');
      final seen = <String>{};
      for (final (status, wire, message) in messages) {
        backend.replies = [
          FakeBackend.error(status, wire, headers: {'retry-after': '1'}),
        ];
        await join(tester);
        await tester.pump(const Duration(seconds: 10)); // automatic retries, Retry-After
        await tester.pumpAndSettle();
        expect(find.text(message()), findsOneWidget, reason: wire);
        expect(find.textContaining('server text'), findsNothing);
        seen.add(message());
      }
      expect(seen, hasLength(messages.length));
      expect(session.connects, isEmpty);
    });
  }

  testWidgets('not_started can be tried again', (tester) async {
    await start(tester, location: '/j/$code');
    backend.replies = [FakeBackend.error(409, 'not_started'), FakeBackend.ok(joinJson)];
    await join(tester);
    expect(find.descendant(of: joinButton, matching: find.text(t.common.retry)), findsOneWidget);
    await tester.tap(joinButton);
    await tester.pumpAndSettle();
    expect(session.connects, hasLength(1));
    expect(find.text(t.join.errors.notStarted), findsNothing);
  });

  testWidgets('rate_limited waits for Retry-After', (tester) async {
    await start(tester, location: '/j/$code');
    backend.replies = [
      FakeBackend.error(429, 'rate_limited', headers: {'retry-after': '3'}),
      FakeBackend.ok(joinJson),
    ];
    await join(tester);
    expect(find.text(t.join.retryIn(seconds: 3)), findsOneWidget);
    await tester.tap(joinButton);
    await tester.pump(const Duration(seconds: 2));
    expect(backend.requests, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(joinButton);
    await tester.pumpAndSettle();
    expect(backend.requests, hasLength(2));
    expect(session.connects, hasLength(1));
  });

  testWidgets('rtc_unavailable is retried with backoff', (tester) async {
    await start(tester, location: '/j/$code');
    final busy = FakeBackend.error(503, 'rtc_unavailable');
    backend.replies = [busy, busy, FakeBackend.ok(joinJson)];
    await tester.enterText(nameField, 'Aziz');
    await tester.tap(joinButton);
    await tester.pump(const Duration(milliseconds: 10));
    expect(backend.requests, hasLength(1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 10));
    expect(backend.requests, hasLength(2));
    await tester.pump(const Duration(seconds: 1));
    expect(backend.requests, hasLength(2), reason: 'the second wait is longer');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(session.connects, hasLength(1));
  });

  testWidgets('leaving the page cancels a join in progress', (tester) async {
    await start(tester, location: '/j/$code');
    backend.replies = [FakeBackend.error(503, 'rtc_unavailable'), FakeBackend.ok(joinJson)];
    await tester.enterText(nameField, 'Aziz');
    await tester.tap(joinButton);
    await tester.pump(const Duration(milliseconds: 10));
    expect(backend.requests, hasLength(1));
    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    expect(backend.requests, hasLength(1));
    expect(session.connects, isEmpty);
  });

  testWidgets('a failed RTC connection is explained', (tester) async {
    await start(tester, location: '/j/$code');
    session.connectError = const RtcException(RtcErrorCode.roomFull, 'room full');
    await join(tester);
    expect(find.text(t.join.errors.roomFull), findsOneWidget);
    session.connectError = const RtcException(RtcErrorCode.timeout, 'timeout');
    await join(tester);
    expect(find.text(t.join.errors.rtcFailed), findsOneWidget);
  });

  testWidgets('the form says why the call ended', (tester) async {
    await start(tester, location: '/j/$code');
    session.endReason = RtcDisconnectReason.removed;
    expect(find.text(t.join.ended.removed), findsNothing);
    await join(tester);
    expect(find.text(t.join.ended.removed), findsOneWidget);
  });

  testWidgets('the server is named only when it is not the home server', (tester) async {
    await start(tester, location: '/j/$code');
    expect(find.byKey(const Key('join.server')), findsNothing);

    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    await paste(tester, 'https://meet.acme.uz/j/$code');
    await tester.tap(find.byKey(const Key('server.confirm')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('join.server')), findsOneWidget);
  });

  testWidgets('the guest name and the camera choice are offered again', (tester) async {
    await start(tester, location: '/j/$code');
    await tester.tap(find.text(t.join.camera));
    await join(tester, name: 'Aziz');

    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    await paste(tester, code);
    expect(tester.widget<TextField>(nameField).controller!.text, 'Aziz');
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('join.camera'))).value, isFalse);
    expect(tester.widget<SwitchListTile>(find.byKey(const Key('join.microphone'))).value, isTrue);
  });

  testWidgets('the last meeting is offered on the home page and joined again from it', (tester) async {
    await start(tester, location: '/j/$code');
    await join(tester);
    session.endReason = RtcDisconnectReason.networkFailed;

    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home.rejoin')), findsOneWidget);
    expect(find.text('Haftalik yig‘ilish'), findsOneWidget);
    expect(find.text(t.meet.rejoin.lost), findsOneWidget);

    await tester.tap(find.byKey(const Key('home.rejoin.go')));
    await tester.pumpAndSettle();
    expect(nameField, findsOneWidget);
    expect(tester.widget<TextField>(nameField).controller!.text, 'Aziz');
  });

  testWidgets('a meeting that has ended is no longer offered', (tester) async {
    await start(tester, location: '/j/$code');
    await join(tester);
    backend.replies = [FakeBackend.error(410, 'meeting_ended')];
    await tester.tap(joinButton);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home.rejoin')), findsNothing);
  });

  testWidgets('the offer can be hidden', (tester) async {
    await start(tester, location: '/j/$code');
    await join(tester);
    await tester.tap(find.byKey(const Key('join.home')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home.rejoin.hide')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('home.rejoin')), findsNothing);
  });

  group('pasted link', () {
    testWidgets('of the home server opens the form at once', (tester) async {
      await start(tester);
      await paste(tester, 'https://meet.ecochain.uz/j/$code');
      expect(nameField, findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('as a bare code opens the home server', (tester) async {
      await start(tester);
      await paste(tester, '  $code ');
      expect(nameField, findsOneWidget);
      await join(tester);
      expect(backend.requests.single.uri, Uri.parse('https://meet.ecochain.uz/api/meetings/join'));
    });

    testWidgets('of an unknown server asks before the first request, once', (tester) async {
      await start(tester);
      await paste(tester, 'https://meet.acme.uz/j/$code');
      expect(find.text(t.join.unknownServer(server: 'meet.acme.uz')), findsOneWidget);
      expect(nameField, findsNothing);
      expect(backend.requests, isEmpty);

      await tester.tap(find.byKey(const Key('server.confirm')));
      await tester.pumpAndSettle();
      expect(backend.requests, isEmpty);
      await join(tester);
      expect(backend.requests.single.uri, Uri.parse('https://meet.acme.uz/api/meetings/join'));

      await tester.tap(find.byKey(const Key('join.home')));
      await tester.pumpAndSettle();
      await paste(tester, 'https://meet.acme.uz/j/$code');
      expect(nameField, findsOneWidget, reason: 'the server is known now');

      await tester.tap(find.byKey(const Key('join.home')));
      await tester.pumpAndSettle();
      await paste(tester, 'https://meet.acme.uz:8443/j/$code');
      expect(nameField, findsNothing, reason: 'another port is another server');
    });

    testWidgets('declining an unknown server sends and remembers nothing', (tester) async {
      await start(tester);
      await paste(tester, 'https://meet.acme.uz/j/$code');
      await tester.tap(find.byKey(const Key('server.decline')));
      await tester.pumpAndSettle();
      await paste(tester, 'https://meet.acme.uz/j/$code');
      expect(find.byKey(const Key('server.confirm')), findsOneWidget);
      expect(backend.requests, isEmpty);
    });

    testWidgets('that is wrong or not https is refused', (tester) async {
      await start(tester);
      await paste(tester, 'https://meet.acme.uz/x');
      expect(find.text(t.join.linkInvalid), findsOneWidget);
      await paste(tester, 'http://meet.acme.uz/j/$code');
      expect(find.text(t.join.linkInsecure), findsOneWidget);
      expect(backend.requests, isEmpty);
    });
  });

  testWidgets('a route with a bad code or server shows an error and sends nothing', (tester) async {
    await start(tester, location: '/j/short');
    expect(find.text(t.join.errors.linkNotFound), findsOneWidget);
    ProviderScope.containerOf(tester.element(find.byType(App)))
        .read(appRouterProvider)
        .go('/j/$code?server=https://evil.uz');
    await tester.pumpAndSettle();
    expect(find.text(t.join.errors.linkNotFound), findsOneWidget);
    expect(nameField, findsNothing);
    expect(backend.requests, isEmpty);
  });
}
