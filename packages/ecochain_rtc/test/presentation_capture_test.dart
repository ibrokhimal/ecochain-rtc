import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fake_server.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('cancelled handoff capture never replaces or ends the old presentation', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final server = await FakeServer.start();
    final session = RtcSession();
    final original = {
      'instance_id': 'instance',
      'revision': 0,
      'presentation': {'id': 'old', 'presenter_id': 'other', 'kind': 'screen', 'paused': false},
      'presentation_offer': {'participant_id': 'me'},
    };
    server.onRequest = (request, _) => FakeServer.ok(
      request,
      request['type'] == 'join'
          ? {
              'session_id': 'session',
              'resumed': true,
              'participant': {
                'participant_id': 'me',
                'identity': 'me',
                'name': 'Me',
                'role': 'participant',
                'tracks': [],
              },
              'participants': [],
              'room': {'room_id': 'room'},
              'capabilities': ['work_tools_v1'],
              'meeting': original,
            }
          : request['type'] == 'meeting.action'
          ? {
              'instance_id': 'instance',
              'revision': 1,
              'presentation': {'id': 'new', 'presenter_id': 'me', 'kind': 'screen'},
            }
          : {},
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('FlutterWebRTC.Method'),
      (call) async {
        if (call.method == 'getDisplayMedia') throw PlatformException(code: 'permission_denied');
        return <String, dynamic>{};
      },
    );
    try {
      await session.connect(
        RtcConnectOptions(url: server.url, token: 't', allowInsecureLocalhost: true, microphone: false, camera: false),
      );
      await expectLater(session.startScreenShare(desktopSourceId: 'window:1'), throwsA(isA<RtcException>()));
      expect(
        server.received.where((r) => r['type'] == 'meeting.action'),
        isEmpty,
        reason: 'No ownership mutation until capture is prepared',
      );
      expect(session.meetingState.presentationId, 'old');
    } finally {
      await session.leave();
      session.dispose();
      await server.close();
      debugDefaultTargetPlatformOverride = null;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('FlutterWebRTC.Method'),
        null,
      );
    }
  });
}
