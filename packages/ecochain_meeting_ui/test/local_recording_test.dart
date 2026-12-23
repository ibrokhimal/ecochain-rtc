import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_meeting_ui/src/meeting_view.dart' show localRecordingName;
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Session extends RtcSession {
  _Session({required this.host});
  final bool host;

  @override
  bool get isHost => host;
  @override
  RtcConnectionState get connectionState => RtcConnectionState.connected;
  @override
  void setVideoLayout({required List<String> visibleParticipantIds, String? pinnedParticipantId}) {}
}

void main() {
  test('the file name is safe and dated', () {
    final at = DateTime(2026, 12, 3, 9, 5);
    expect(localRecordingName('Reja: Q1/Q2?', at), 'Reja Q1 Q2 2026-12-03 09.05.mp4');
    expect(localRecordingName('//', at), 'Ecochain Meet 2026-12-03 09.05.mp4');
  });

  for (final host in [true, false]) {
    testWidgets('recording to this computer is ${host ? '' : 'not '}offered to ${host ? 'the host' : 'others'}', (
      tester,
    ) async {
      final session = _Session(host: host);
      addTearDown(session.dispose);
      await tester.pumpWidget(MaterialApp(home: MeetingView(session: session)));
      final more = find.text('Yana');
      expect(more, host ? findsOneWidget : findsNothing);
      if (host) {
        await tester.tap(find.byIcon(MeetIcons.more));
        await tester.pumpAndSettle();
        expect(find.text(MeetingStrings.recordHere), findsOneWidget);
      }
    }, variant: const TargetPlatformVariant({TargetPlatform.macOS}));
  }
}
