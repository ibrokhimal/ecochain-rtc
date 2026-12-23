import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_meeting_ui/src/meeting_tools_panel.dart';
import 'package:ecochain_meeting_ui/src/meeting_view.dart' show localRecordingName;
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

RtcParticipant _person(String id, {bool local = false, RtcRole role = RtcRole.participant}) => RtcParticipant(
  id: id,
  identity: id,
  name: id,
  role: role,
  isLocal: local,
  connected: true,
  tracks: const [],
  isSpeaking: false,
);

class _Session extends RtcSession {
  _Session({required this.host, this.recorder = true});
  final bool host;
  final bool recorder;
  final sent = <Map<String, dynamic>>[];
  List<RtcLocalRecording> entries = const [];

  void show(Map<String, RtcLocalRecordingStatus> statuses) {
    entries = [
      for (final MapEntry(:key, :value) in statuses.entries)
        RtcLocalRecording(participantId: key, name: key, status: value),
    ];
    notifyListeners();
  }

  @override
  bool get isHost => host;
  @override
  bool get supportsLocalRecording => recorder;
  @override
  bool get supportsMeetingTools => true;
  @override
  List<RtcLocalRecording> get localRecordings => entries;
  @override
  RtcParticipant? get localParticipant => _person('Men', local: true, role: host ? RtcRole.host : RtcRole.participant);
  @override
  List<RtcParticipant> get participants => [localParticipant!, _person('Ali'), _person('Vali')];
  @override
  RtcConnectionState get connectionState => RtcConnectionState.connected;
  @override
  bool get isActive => true;
  @override
  void setVideoLayout({required List<String> visibleParticipantIds, String? pinnedParticipantId}) {}
  @override
  Future<void> requestLocalRecording() async => show({'Men': RtcLocalRecordingStatus.requested});
  @override
  Future<void> cancelLocalRecordingRequest() async => show({});
  @override
  Future<Map<String, dynamic>> meetingAction(Map<String, dynamic> action) async {
    sent.add(action);
    return {};
  }
}

void main() {
  const requested = RtcLocalRecordingStatus.requested;
  const allowed = RtcLocalRecordingStatus.allowed;
  const recording = RtcLocalRecordingStatus.recording;

  test('the file name is safe and dated', () {
    final at = DateTime(2026, 12, 3, 9, 5);
    expect(localRecordingName('Reja: Q1/Q2?', at), 'Reja Q1 Q2 2026-12-03 09.05.mp4');
    expect(localRecordingName('//', at), 'Ecochain Meet 2026-12-03 09.05.mp4');
  });

  Future<_Session> open(WidgetTester tester, {required bool host, bool recorder = true}) async {
    // The tiles make video renderers.
    for (final name in ['FlutterWebRTC.Method', 'FlutterWebRTC.Event', 'FlutterWebRTC/Texture1']) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => call.method == 'createVideoRenderer' ? {'textureId': 1} : null,
      );
    }
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = _Session(host: host, recorder: recorder);
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MeetingView(session: session)),
      ),
    );
    return session;
  }

  // Notices hide after 3 s; pumpAndSettle would wait for the elapsed clock.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> choose(WidgetTester tester, String entry) async {
    await tester.tap(find.byIcon(MeetIcons.more));
    await settle(tester);
    await tester.tap(find.text(entry));
    await settle(tester);
  }

  testWidgets('a host may record at once', (tester) async {
    await open(tester, host: true);
    await tester.tap(find.byIcon(MeetIcons.more));
    await settle(tester);
    expect(find.text(MeetingStrings.recordHere), findsOneWidget);
    expect(find.text(MeetingStrings.askToRecordHere), findsNothing);
  });

  testWidgets('without a recorder nothing is offered, but the badge shows', (tester) async {
    final session = await open(tester, host: false, recorder: false);
    expect(find.byIcon(MeetIcons.more), findsNothing);
    session.show({'Ali': recording});
    await settle(tester);
    expect(find.text('Ali yozib olmoqda'), findsNWidgets(2), reason: 'badge and notice');
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.text('Ali yozib olmoqda'), findsOneWidget, reason: 'the badge stays');
    session.show({'Ali': recording, 'Vali': recording});
    await settle(tester);
    expect(find.text('2 kişi yozib olmoqda'), findsOneWidget);
    session.show({});
    await tester.pump(const Duration(seconds: 4));
    await settle(tester);
    expect(find.textContaining('yozib olmoqda'), findsNothing);
  });

  testWidgets('others ask first and hear the answer', (tester) async {
    final session = await open(tester, host: false);
    await choose(tester, MeetingStrings.askToRecordHere);
    expect(session.entries.single.status, requested);

    // Taking it back is not a refusal.
    await choose(tester, MeetingStrings.cancelRecordRequest);
    expect(find.text(MeetingStrings.recordingDenied), findsNothing);

    await choose(tester, MeetingStrings.askToRecordHere);
    session.show({});
    await settle(tester);
    expect(find.text(MeetingStrings.recordingDenied), findsOneWidget);

    session.show({'Men': requested});
    session.show({'Men': allowed});
    await settle(tester);
    expect(find.text(MeetingStrings.startRecordingNow), findsOneWidget);
    await tester.tap(find.byIcon(MeetIcons.more));
    await settle(tester);
    expect(find.text(MeetingStrings.recordHere), findsOneWidget);

    session.show({});
    await settle(tester);
    expect(find.text(MeetingStrings.recordingRevoked), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
  });

  testWidgets('a host is told, answers in the panel and can end a recording', (tester) async {
    final session = await open(tester, host: true);
    session.show({'Ali': requested, 'Vali': recording});
    await settle(tester);
    expect(meetingUsersAttention(session), 1);
    await tester.tap(find.byTooltip(MeetingStrings.users));
    await settle(tester);
    await tester.tap(find.byTooltip('Ruxsat beriş'));
    await settle(tester);
    expect(session.sent.single, {'type': 'local_recording.respond', 'participant_id': 'Ali', 'allow': true});

    await tester.tap(find.byTooltip('Qatnaşçini boşqariş').last);
    await settle(tester);
    await tester.tap(find.text('Yozişini töxtatiş'));
    await settle(tester);
    expect(session.sent.last, {'type': 'local_recording.respond', 'participant_id': 'Vali', 'allow': false});
    await tester.pump(const Duration(seconds: 4));
  });
}
