import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:ecochain_meeting_ui/src/screen_source_picker.dart';

void main() {
  testWidgets('window selection returns its exact source id', (tester) async {
    RtcScreenSource? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                selected = await showScreenSourcePicker(
                  context,
                  load: () async => [const RtcScreenSource(id: 'w42', name: 'Project', isWindow: true)],
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oynalar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Project'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ulashish'));
    await tester.pumpAndSettle();
    expect(selected?.id, 'w42');
  });
}
