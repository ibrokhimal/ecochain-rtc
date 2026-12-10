import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends RtcSession {
  _Session(this.screenShareSupport, {this.offered = false, this.sharing = false, this.error});

  @override
  final RtcScreenShareSupport screenShareSupport;
  final bool offered;
  final bool sharing;
  final RtcException? error;
  final calls = <String>[];

  @override
  RtcConnectionState get connectionState => RtcConnectionState.connected;

  @override
  bool get screenShareEnabled => sharing;

  @override
  RtcParticipant? get localParticipant => const RtcParticipant(
    id: 'me',
    identity: 'me',
    name: 'Me',
    role: RtcRole.participant,
    isLocal: true,
    connected: true,
    tracks: [],
  );

  @override
  RtcMeetingState get meetingState => RtcMeetingState.fromJson({
    'instance_id': 'instance',
    'revision': 1,
    if (offered) 'presentation_offer': {'participant_id': 'me'},
  });

  @override
  Future<List<RtcScreenSource>> listScreenSources() async {
    calls.add('list');
    return const [RtcScreenSource(id: 'screen:1', name: 'Display', isWindow: false)];
  }

  @override
  Future<void> startScreenShare({String? desktopSourceId}) async {
    calls.add('start $desktopSourceId');
    if (error != null) throw error!;
  }

  @override
  Future<void> switchScreenShare([String? sourceId]) async => calls.add('switch $sourceId');
}

Future<void> _open(WidgetTester tester, _Session session) async {
  tester.view.physicalSize = const Size(1200, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: MeetingView(session: session)));
  await tester.pump();
}

Future<void> _close(WidgetTester tester, _Session session) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 4));
  session.dispose();
}

void main() {
  testWidgets('a browser starts its own picker instead of listing sources', (tester) async {
    final session = _Session(RtcScreenShareSupport.browserPicker);
    await _open(tester, session);
    await tester.tap(find.byIcon(session.sharing ? MeetIcons.stopShare : MeetIcons.share));
    await tester.pump();
    expect(session.calls, ['start null']);
    expect(find.text('Nimani ulashamiz?'), findsNothing);
    await _close(tester, session);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('switching the source in a browser also uses its picker', (tester) async {
    final session = _Session(RtcScreenShareSupport.browserPicker, sharing: true);
    await _open(tester, session);
    await tester.tap(find.byIcon(session.sharing ? MeetIcons.stopShare : MeetIcons.share));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Boshqa oyna yoki monitor'));
    await tester.pump(const Duration(seconds: 1));
    expect(session.calls, ['switch null']);
    await _close(tester, session);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('closing the browser picker does not blame the microphone or camera', (tester) async {
    final session = _Session(
      RtcScreenShareSupport.browserPicker,
      error: const RtcException(RtcErrorCode.permissionDenied, 'NotAllowedError'),
    );
    await _open(tester, session);
    await tester.tap(find.byIcon(session.sharing ? MeetIcons.stopShare : MeetIcons.share));
    await tester.pump();
    expect(find.text(MeetingStrings.screenShareDenied), findsOneWidget);
    expect(find.text(MeetingStrings.error(RtcErrorCode.permissionDenied)), findsNothing);
    await _close(tester, session);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets('a phone explains a presentation offer it cannot accept', (tester) async {
    final session = _Session(RtcScreenShareSupport.unsupported, offered: true);
    await _open(tester, session);
    expect(find.text(MeetingStrings.screen), findsNothing);
    expect(find.text(MeetingStrings.screenShareUnsupported), findsOneWidget);
    expect(find.text('Manbani tanlash'), findsNothing);
    expect(find.text('Rad etish'), findsOneWidget);
    await _close(tester, session);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a desktop app still lists sources', (tester) async {
    final session = _Session(RtcScreenShareSupport.appPicker);
    await _open(tester, session);
    await tester.tap(find.byIcon(session.sharing ? MeetIcons.stopShare : MeetIcons.share));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Nimani ulashamiz?'), findsOneWidget);
    await tester.pump(); // The list arrives after the dialog opens.
    await tester.tap(find.text('Display'));
    await tester.pump();
    await tester.tap(find.text('Ulashish'));
    await tester.pump(const Duration(seconds: 1));
    expect(session.calls, ['list', 'start screen:1']);
    await _close(tester, session);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
