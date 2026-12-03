import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:ecochain_meeting_ui/src/collaboration_canvas.dart';

void main() {
  test('annotation mapping excludes letterbox and round trips', () {
    final rect = fittedVideoRect(const Size(1000, 800), const Size(1920, 1080));
    expect(rect.left, closeTo(0, 1e-9));
    expect(rect.top, closeTo(118.75, 1e-9));
    expect(rect.width, closeTo(1000, 1e-9));
    expect(rect.height, closeTo(562.5, 1e-9));
    final point = normalizeCanvasPoint(const Offset(500, 400), rect)!;
    expect(point.dx, closeTo(.5, 1e-9));
    expect(point.dy, closeTo(.5, 1e-9));
    expect(normalizeCanvasPoint(const Offset(500, 10), rect), isNull);
  });
  testWidgets('paused presentation hides child and drawing', (tester) async {
    final state = RtcMeetingState.fromJson({
      'instance_id': 'a',
      'revision': 1,
      'presentation': {'id': 'p', 'presenter_id': 'me', 'paused': true, 'kind': 'screen', 'page': 0},
      'objects': [],
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CollaborationCanvas(
            state: state,
            participantId: 'me',
            isHost: false,
            onAction: (_) async {},
            child: const Text('sensitive frame'),
          ),
        ),
      ),
    );
    expect(find.text('sensitive frame'), findsNothing);
    expect(find.text('Taqdimot vaqtincha to‘xtatildi'), findsOneWidget);
  });

  testWidgets('a finished stroke stays visible until the server confirms it', (tester) async {
    RtcMeetingState board(List<Map<String, dynamic>> objects) => RtcMeetingState.fromJson({
      'instance_id': 'a',
      'revision': 1,
      'presentation': {'id': 'p', 'presenter_id': 'me', 'paused': false, 'kind': 'board', 'page': 0},
      'objects': objects,
    });
    final sent = <Map<String, dynamic>>[];
    final reply = Completer<void>();
    Widget canvas(RtcMeetingState state) => MaterialApp(
      home: Scaffold(
        body: CollaborationCanvas(
          state: state,
          participantId: 'me',
          isHost: false,
          onAction: (a) {
            sent.add(a);
            return reply.future;
          },
          child: const SizedBox.expand(),
        ),
      ),
    );
    List<dynamic> painted() => [
      for (final w in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
        if (w.painter.runtimeType.toString() == '_AnnotationPainter') ...(w.painter! as dynamic).objects as List,
    ];

    await tester.pumpWidget(canvas(board(const [])));
    await tester.tap(find.byTooltip('Qalam'));
    await tester.pump();
    final area = tester.getRect(find.byType(CollaborationCanvas));
    await tester.dragFrom(area.center, const Offset(80, 40));
    await tester.pump();

    // Released, the server has not answered yet: the stroke is still drawn.
    final add = sent.singleWhere((a) => a['type'] == 'object.add');
    expect(painted(), hasLength(1));

    // The echo arrives: drawn once, from the server state.
    final object = {...add['object'] as Map<String, dynamic>, 'presentation_id': 'p', 'page': 0};
    await tester.pumpWidget(canvas(board([object])));
    reply.complete();
    await tester.pump();
    expect(painted(), hasLength(1));
  });
}
