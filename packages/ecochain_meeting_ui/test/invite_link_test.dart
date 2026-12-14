import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _ConnectedSession extends RtcSession {
  @override
  RtcConnectionState get connectionState => RtcConnectionState.connected;

  @override
  List<RtcParticipant> get participants => const [
    RtcParticipant(
      id: 'p0',
      identity: 'user:1',
      name: 'Host',
      role: RtcRole.host,
      isLocal: true,
      connected: true,
      tracks: [],
    ),
  ];

  @override
  void setVideoLayout({required List<String> visibleParticipantIds, String? pinnedParticipantId}) {}
}

void main() {
  final link = Uri.parse('https://meet.example.uz/j/k7Qm2xV9pR4tLw8sZn3bYc');

  testWidgets('the top bar copies the meeting link and says so', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final session = _ConnectedSession();
    addTearDown(session.dispose);

    await tester.pumpWidget(MaterialApp(home: MeetingView(session: session, inviteLink: link)));
    await tester.tap(find.byTooltip(MeetingStrings.copyLink));
    await tester.pump();

    expect(copied, link.toString());
    expect(find.text(MeetingStrings.linkCopied), findsOneWidget);
    await tester.pump(const Duration(seconds: 4)); // the notice goes away
    await tester.pump(const Duration(seconds: 1)); // and its fade-out ends
    expect(find.text(MeetingStrings.linkCopied), findsNothing);
  });

  testWidgets('without a link there is no copy button', (tester) async {
    final session = _ConnectedSession();
    addTearDown(session.dispose);

    await tester.pumpWidget(MaterialApp(home: MeetingView(session: session)));

    expect(find.byTooltip(MeetingStrings.copyLink), findsNothing);
  });
}
