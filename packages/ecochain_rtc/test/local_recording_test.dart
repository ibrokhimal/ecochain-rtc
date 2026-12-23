import 'dart:async';

import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fake_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('ecochain_rtc/local_recording');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late FakeServer server;
  late RtcSession session;
  late List<RtcLocalRecordingEnded> ended;
  late List<MethodCall> calls;
  PlatformException? failure;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    calls = [];
    ended = [];
    failure = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'start' && failure != null) throw failure!;
      return null;
    });
    server = await FakeServer.start();
    server.onRequest = (request, _) => FakeServer.ok(
      request,
      request['type'] == 'join'
          ? {
              'session_id': 's',
              'resumed': true,
              'participant': {'participant_id': 'me', 'identity': 'me', 'name': 'Me', 'role': 'host', 'tracks': []},
              'participants': [],
              'room': {'room_id': 'room'},
            }
          : {},
    );
    session = RtcSession();
    session.events.listen((event) {
      if (event is RtcLocalRecordingEnded) ended.add(event);
    });
    await session.connect(
      RtcConnectOptions(url: server.url, token: 't', allowInsecureLocalhost: true, microphone: false, camera: false),
    );
  });

  tearDown(() async {
    await session.leave();
    session.dispose();
    await server.close();
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('leaving the meeting completes the file', () async {
    await session.startLocalRecording('/tmp/a.mp4');
    expect(session.localRecordingActive, isTrue);
    expect(calls.single.arguments, {'path': '/tmp/a.mp4', 'microphone': false}, reason: 'the microphone is off');
    await session.leave();
    expect(calls.last.method, 'stop');
    expect(session.localRecordingActive, isFalse);
    expect(ended.single.path, '/tmp/a.mp4');
    expect(ended.single.error, isNull);
  });

  test('a missing permission leaves nothing running', () async {
    failure = PlatformException(code: 'denied');
    await expectLater(
      session.startLocalRecording('/tmp/a.mp4'),
      throwsA(isA<RtcException>().having((e) => e.code, 'code', RtcErrorCode.permissionDenied)),
    );
    expect(session.localRecordingActive, isFalse);
    failure = null;
    await session.startLocalRecording('/tmp/a.mp4');
    expect(session.localRecordingActive, isTrue);
  });

  test('a failed start does not hide the recording asked for after it', () async {
    final first = Completer<void>();
    var starts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method != 'start' || ++starts > 1) return null;
      await first.future;
      throw PlatformException(code: 'failed');
    });
    final a = expectLater(session.startLocalRecording('/tmp/a.mp4'), throwsA(isA<RtcException>()));
    await pumpEventQueue();
    await session.stopLocalRecording();
    final b = session.startLocalRecording('/tmp/b.mp4');
    await pumpEventQueue();
    expect(starts, 1, reason: 'the second waits until the first is over');
    first.complete();
    await a;
    await b;
    expect(session.localRecordingActive, isTrue);
    await session.leave();
    expect(calls.map((c) => c.method), ['start', 'stop', 'start', 'stop']);
  });

  test('a recorder that hangs does not keep the meeting open', () async {
    await session.startLocalRecording('/tmp/a.mp4');
    messenger.setMockMethodCallHandler(channel, (_) => Completer<Object?>().future);
    await session.leave().timeout(const Duration(seconds: 8));
    expect(session.isActive, isFalse);
  });

  test('a recording that breaks off is reported once', () async {
    await session.startLocalRecording('/tmp/a.mp4');
    await messenger.handlePlatformMessage(
      channel.name,
      channel.codec.encodeMethodCall(const MethodCall('ended', 'disk full')),
      (_) {},
    );
    await session.stopLocalRecording();
    expect(session.localRecordingActive, isFalse);
    expect(ended.single.error, 'disk full');
  });
}
