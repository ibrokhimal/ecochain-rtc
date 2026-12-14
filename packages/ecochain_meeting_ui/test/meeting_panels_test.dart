import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends RtcSession {
  _Session({required this.host});

  final bool host;

  static const _me = RtcParticipant(
    id: 'me',
    identity: 'user:1',
    name: 'Aziza',
    role: RtcRole.host,
    isLocal: true,
    connected: true,
    tracks: [],
  );
  static const _bob = RtcParticipant(
    id: 'bob',
    identity: 'guest:2',
    name: 'Bobur',
    role: RtcRole.participant,
    isLocal: false,
    connected: true,
    tracks: [],
  );

  @override
  RtcConnectionState get connectionState => RtcConnectionState.connected;

  @override
  bool get supportsMeetingTools => true;

  @override
  bool get isHost => host;

  @override
  RtcParticipant? get localParticipant => _me;

  @override
  List<RtcParticipant> get participants => const [_me, _bob];

  @override
  List<Map<String, dynamic>> get waitingParticipants => const [
    {'id': 'w1', 'name': 'Mehmon Karim'},
  ];

  @override
  RtcMeetingState get meetingState => RtcMeetingState.fromJson({
    'instance_id': 'instance',
    'revision': 1,
    'hands': [
      {'participant_id': 'bob'},
    ],
  });

  @override
  void setVideoLayout({required List<String> visibleParticipantIds, String? pinnedParticipantId}) {}
}

Future<void> _pumpWide(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(home: child));
}

Future<void> _open(WidgetTester tester, String tooltip) async {
  await tester.tap(find.byTooltip(tooltip));
  await tester.pump();
}

String _badge(WidgetTester tester) => tester
    .widget<Text>(find.descendant(of: find.byKey(const Key('meeting.barBadge')), matching: find.byType(Text)))
    .data!;

void main() {
  final link = Uri.parse('https://meet.example.uz/j/k7Qm2xV9pR4tLw8sZn3bYc');

  testWidgets('the top bar has users, materials, link and settings', (tester) async {
    final session = _Session(host: true);
    addTearDown(session.dispose);
    await _pumpWide(tester, MeetingView(session: session, inviteLink: link));

    for (final tooltip in [
      MeetingStrings.users,
      MeetingStrings.materials,
      MeetingStrings.copyLink,
      MeetingStrings.settings,
    ]) {
      expect(find.byTooltip(tooltip), findsOneWidget, reason: tooltip);
    }
    expect(find.byTooltip('Uchrashuv vositalari'), findsNothing);
  });

  testWidgets('the host sees raised hands and guests asking to join on the users button', (tester) async {
    final session = _Session(host: true);
    addTearDown(session.dispose);
    await _pumpWide(tester, MeetingView(session: session));

    expect(_badge(tester), '2');

    await _open(tester, MeetingStrings.users);
    expect(find.text('Kirishga ruxsat so‘rayotganlar (1)'), findsOneWidget);
    expect(find.text('Mehmon Karim'), findsOneWidget);
    expect(find.byTooltip('Qabul qilish'), findsOneWidget);
    expect(find.text('Qo‘l ko‘targanlar (1)'), findsOneWidget);
    expect(find.text('Ishtirokchilar (2)'), findsOneWidget);
    // Room switches live in settings now.
    expect(find.text('Xonani qulflash'), findsNothing);
  });

  testWidgets('a participant counts only raised hands', (tester) async {
    final session = _Session(host: false);
    addTearDown(session.dispose);
    await _pumpWide(tester, MeetingView(session: session));

    expect(_badge(tester), '1');
    await _open(tester, MeetingStrings.users);
    expect(find.text('Mehmon Karim'), findsNothing);
  });

  testWidgets('materials keep the six tools and no people tab', (tester) async {
    final session = _Session(host: true);
    addTearDown(session.dispose);
    await _pumpWide(tester, MeetingView(session: session));

    await _open(tester, MeetingStrings.materials);
    for (final tab in ['Qaydlar', 'Agenda', 'Vazifalar', 'Qarorlar', 'Savollar', 'So‘rovlar']) {
      expect(find.widgetWithText(Tab, tab), findsOneWidget, reason: tab);
    }
    expect(find.widgetWithText(Tab, 'Odamlar'), findsNothing);
  });

  testWidgets('settings hold the host switches and the language', (tester) async {
    final session = _Session(host: true);
    addTearDown(session.dispose);
    String? chosen;
    await _pumpWide(
      tester,
      MeetingView(
        session: session,
        languages: MeetingLanguages(
          names: const {'uz': 'O‘zbekcha', 'ru': 'Русский', 'en': 'English'},
          current: 'uz',
          onChanged: (code) => chosen = code,
        ),
      ),
    );

    await _open(tester, MeetingStrings.settings);
    expect(find.text('Xonani qulflash'), findsOneWidget);
    expect(find.text('Kutish xonasi'), findsOneWidget);
    expect(find.text('Til'), findsOneWidget);

    await tester.tap(find.text('O‘zbekcha'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Русский').last);
    await tester.pump();
    expect(chosen, 'ru');
  });

  testWidgets('a participant sees only the language in settings', (tester) async {
    final session = _Session(host: false);
    addTearDown(session.dispose);
    await _pumpWide(
      tester,
      MeetingView(
        session: session,
        languages: MeetingLanguages(names: const {'uz': 'O‘zbekcha'}, current: 'uz', onChanged: (_) {}),
      ),
    );

    await _open(tester, MeetingStrings.settings);
    expect(find.text('Xonani qulflash'), findsNothing);
    expect(find.text('Til'), findsOneWidget);
  });

  testWidgets('switching the language redraws the open meeting screen', (tester) async {
    addTearDown(() => MeetingStrings.language = 'uz');
    final session = _Session(host: true);
    addTearDown(session.dispose);
    await _pumpWide(tester, MeetingView(session: session));
    await _open(tester, MeetingStrings.settings);
    expect(find.text('Xonani qulflash'), findsOneWidget);

    MeetingStrings.language = 'ru';
    await tester.pump();
    expect(find.text('Заблокировать комнату'), findsOneWidget);
    expect(find.byTooltip('Пользователи'), findsOneWidget);
    expect(find.text('Xonani qulflash'), findsNothing);

    MeetingStrings.language = 'en-US';
    await tester.pump();
    expect(MeetingStrings.language, 'en');
    expect(find.text('Lock the room'), findsOneWidget);
  });

  test('an unknown language falls back to English', () {
    addTearDown(() => MeetingStrings.language = 'uz');
    MeetingStrings.language = 'de';
    expect(MeetingStrings.leave, 'Leave');
  });
}
