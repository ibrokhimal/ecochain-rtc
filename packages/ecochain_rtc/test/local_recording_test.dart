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

  // What the server does with `local_recording.*`.
  late String role;
  late bool resumed;
  late int revision;
  String? own;

  Map<String, dynamic> snapshot() => {
    'revision': revision,
    'entries': [
      if (own != null) {'participant_id': 'me', 'name': 'Me', 'status': own},
    ],
  };

  void push(String? status) {
    own = status;
    revision++;
    server.push('local_recording.changed', snapshot());
  }

  List<String> actions() => [
    for (final request in server.received)
      if (request['type'] == 'meeting.action')
        ((request['data'] as Map)['action'] as Map)['type'].toString().replaceFirst('local_recording.', ''),
  ];

  Future<void> until(bool Function() done) async {
    for (var i = 0; !done(); i++) {
      if (i > 300) fail('timed out');
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  Map<String, dynamic> answer(Map<String, dynamic> request) {
    if (request['type'] == 'join') {
      return FakeServer.ok(request, {
        'session_id': 's',
        'resumed': resumed,
        'capabilities': ['work_tools_v1', 'local_recording_v1'],
        'local_recordings': snapshot(),
        'participant': {'participant_id': 'me', 'identity': 'me', 'name': 'Me', 'role': role, 'tracks': []},
        'participants': [],
        'room': {'room_id': 'room'},
      });
    }
    if (request['type'] != 'meeting.action') return FakeServer.ok(request, {});
    switch (((request['data'] as Map)['action'] as Map)['type']) {
      case 'local_recording.request':
        own = 'requested';
      case 'local_recording.start':
        if (role != 'host' && own != 'allowed' && own != 'recording') return FakeServer.error(request, 'forbidden');
        own = 'recording';
      case 'local_recording.stop':
        own = role != 'host' && own != 'requested' && own != null ? 'allowed' : null;
    }
    revision++;
    return FakeServer.ok(request, snapshot());
  }

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    calls = [];
    ended = [];
    failure = null;
    role = 'host';
    resumed = true;
    revision = 0;
    own = null;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'start' && failure != null) throw failure!;
      return null;
    });
    server = await FakeServer.start();
    server.onRequest = (request, _) => answer(request);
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

  test('without a host nothing is captured; permission arrives as an event', () async {
    await session.leave();
    role = 'participant';
    await session.connect(
      RtcConnectOptions(url: server.url, token: 't', allowInsecureLocalhost: true, microphone: false, camera: false),
    );
    await expectLater(
      session.startLocalRecording('/tmp/a.mp4'),
      throwsA(isA<RtcException>().having((e) => e.code, 'code', RtcErrorCode.forbidden)),
    );
    expect(calls, isEmpty, reason: 'the recorder was never asked');

    await session.requestLocalRecording();
    expect(session.ownLocalRecording?.status, RtcLocalRecordingStatus.requested);
    push('allowed');
    await until(() => session.ownLocalRecording?.status == RtcLocalRecordingStatus.allowed);
    await session.startLocalRecording('/tmp/a.mp4');
    expect(session.ownLocalRecording?.status, RtcLocalRecordingStatus.recording);

    // The host ends it: the file is completed.
    push(null);
    await until(() => ended.isNotEmpty);
    expect(session.localRecordingActive, isFalse);
    expect(calls.last.method, 'stop');
  });

  test('an older event does not undo the answer', () async {
    await session.startLocalRecording('/tmp/a.mp4');
    server.push('local_recording.changed', {'revision': 0, 'entries': <Object>[]});
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(session.localRecordingActive, isTrue);
  });

  test('a stopped or failed recording is withdrawn', () async {
    await session.startLocalRecording('/tmp/a.mp4');
    await session.stopLocalRecording();
    await until(() => session.localRecordings.isEmpty);
    failure = PlatformException(code: 'failed');
    await expectLater(session.startLocalRecording('/tmp/a.mp4'), throwsA(isA<RtcException>()));
    await until(() => session.localRecordings.isEmpty);
    expect(actions(), ['start', 'stop', 'start', 'stop']);
  });

  for (final allowed in [true, false]) {
    test('a new server session ${allowed ? 'is told about' : 'without permission ends'} the recording', () async {
      await session.startLocalRecording('/tmp/a.mp4');
      // As if the server had restarted.
      own = null;
      revision = 0;
      if (!allowed) role = 'participant';
      await server.sockets.last.close(1011);
      await until(() => actions().length >= 2);
      await until(() => allowed ? session.localRecordings.isNotEmpty : ended.isNotEmpty);
      expect(actions().take(2), ['start', 'start']);
      expect(session.localRecordingActive, allowed);
    });
  }

  test('a start stopped halfway fails, and blocks another until it is over', () async {
    final first = Completer<void>();
    var starts = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method != 'start' || ++starts > 1) return null;
      await first.future;
      throw PlatformException(code: 'failed');
    });
    final a = expectLater(session.startLocalRecording('/tmp/a.mp4'), throwsA(isA<RtcException>()));
    await until(() => starts == 1);
    await session.stopLocalRecording();
    await expectLater(session.startLocalRecording('/tmp/b.mp4'), throwsA(isA<RtcException>()));
    expect(starts, 1);
    first.complete();
    await a;
    await session.startLocalRecording('/tmp/b.mp4');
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
