import 'package:ecochain_meeting_ui/src/meeting_processing.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('SRT export preserves time/speaker and removes subtitle markup', () {
    expect(
      transcriptSrt([
        {'start_ms': 3723456, 'end_ms': 3725000, 'name': 'Ali', 'text': '<b>Qaror</b> --> tayyor'},
      ]),
      '1\n01:02:03,456 --> 01:02:05,000\nAli: Qaror → tayyor\n',
    );
  });
  testWidgets('host reviews edited draft and must explicitly confirm before applying', (tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final archive = _ReviewedArchive();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MeetingProcessing(
            state: RtcMeetingState.fromJson({
              'revision': 9,
              'members': ['ali'],
              'jobs': [
                {
                  'id': 'summary',
                  'kind': 'summary',
                  'status': 'draft',
                  'draft': {'summary': 'Qoralama', 'decisions': [], 'tasks': []},
                },
              ],
            }),
            archive: archive,
            onChanged: () async {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tekshirish'));
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Tasdiqlash')).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, 'Xulosa'), 'Tekshirilgan xulosa');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Tasdiqlash'));
    await tester.pumpAndSettle();
    expect(archive.applied?['revision'], 9);
    expect((archive.applied?['draft'] as Map)['summary'], 'Tekshirilgan xulosa');
    expect(tester.takeException(), isNull);
  });
  testWidgets('read-only member sees transcript and draft without approval actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MeetingProcessing(
            state: RtcMeetingState.fromJson({
              'jobs': [
                {
                  'id': 't',
                  'kind': 'transcript',
                  'status': 'ready',
                  'mode': 'live',
                  'segments': [
                    {'name': 'Ali', 'text': 'Hisobot tayyor', 'start_ms': 1000, 'end_ms': 2000},
                  ],
                },
                {
                  'id': 's',
                  'kind': 'summary',
                  'status': 'draft',
                  'draft': {'summary': 'Tekshirilmagan xulosa'},
                },
              ],
            }),
            archive: null,
            onChanged: () async {},
          ),
        ),
      ),
    );
    expect(find.text('Tekshirilmagan xulosa'), findsOneWidget);
    expect(find.text('Tekshirish'), findsNothing);
    await tester.tap(find.text('Jonli uchrashuv transkripti'));
    await tester.pumpAndSettle();
    expect(find.text('Hisobot tayyor'), findsOneWidget);
    expect(find.text('01:01 · Ali'), findsNothing);
    expect(find.text('00:01 · Ali'), findsOneWidget);
  });
}

class _ReviewedArchive extends RtcArchiveClient {
  _ReviewedArchive()
    : super(
        signalingUrl: Uri.parse('ws://127.0.0.1'),
        instanceId: 'i',
        archiveToken: 'r',
        liveToken: 'l',
        manageToken: 'm',
      );
  Map<String, dynamic>? applied;
  @override
  Future<Map<String, dynamic>> confirmSummary({
    required String jobId,
    required int expectedRevision,
    required Map<String, dynamic> draft,
  }) async {
    applied = {'job': jobId, 'revision': expectedRevision, 'draft': draft};
    return {};
  }
}
