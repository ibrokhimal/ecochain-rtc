import 'package:ecochain_meet_app/features/join/data/join_api.dart';
import 'package:ecochain_meet_app/features/join/data/join_servers.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/meetings/presentation/widgets/create_meeting_dialog.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../auth/fake_auth.dart';
import '../join/fake_backend.dart';

void main() {
  late FakeBackend backend;
  late List<String> clipboard;

  final title = find.byKey(const Key('meeting.title'));
  final create = find.byKey(const Key('meeting.create'));

  setUp(() {
    backend = FakeBackend()
      ..replies = [
        (201, {'id': 'mt_1', 'url': 'https://meet.ecochain.uz/j/$code'}, const <String, String>{}),
      ];
    clipboard = [];
  });

  Future<void> open(WidgetTester tester) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') clipboard.add((call.arguments as Map)['text'] as String);
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Builder(
              builder: (context) =>
                  TextButton(onPressed: () => CreateMeetingDialog.show(context), child: const Text('open')),
            ),
          ),
        ),
        GoRoute(path: '/j/:code', builder: (_, state) => Text('joined ${state.uri}')),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          joinHttpAdapterProvider.overrideWithValue(backend),
          homeServerProvider.overrideWithValue(MeetServer.tryParse('meet.ecochain.uz')),
          authServiceProvider.overrideWith(SignedInAuth.new),
        ],
        child: TranslationProvider(
          child: MaterialApp.router(theme: meetingTheme(), routerConfig: router),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  FilledButton button(WidgetTester tester) => tester.widget<FilledButton>(create);

  testWidgets('Create is disabled until there is a name', (tester) async {
    await open(tester);
    expect(button(tester).onPressed, isNull);
    await tester.enterText(title, '   ');
    await tester.pump();
    expect(button(tester).onPressed, isNull);
    await tester.enterText(title, 'Sinov');
    await tester.pump();
    expect(button(tester).onPressed, isNotNull);
  });

  testWidgets('a name over 200 characters is explained and not sent', (tester) async {
    await open(tester);
    await tester.enterText(title, 'x' * 201);
    await tester.pump();
    expect(find.text(t.meetings.errors.titleTooLong), findsOneWidget);
    expect(button(tester).onPressed, isNull);
    expect(backend.requests, isEmpty);
  });

  testWidgets('creating shows the link; Copy puts it on the clipboard', (tester) async {
    await open(tester);
    await tester.enterText(title, 'Sinov');
    await tester.tap(find.text(t.meetings.lobby));
    await tester.pump();
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(backend.requests.single.data, {'title': 'Sinov', 'guests_allowed': true, 'lobby_enabled': true});
    expect(find.text('https://meet.ecochain.uz/j/$code'), findsOneWidget);

    await tester.tap(find.byKey(const Key('meeting.copy')));
    await tester.pumpAndSettle();
    expect(clipboard, ['https://meet.ecochain.uz/j/$code']);
    expect(find.text(t.meetings.copied), findsOneWidget);
  });

  testWidgets('Join now opens the join page of the home server link', (tester) async {
    await open(tester);
    await tester.enterText(title, 'Sinov');
    await tester.pump();
    await tester.tap(create);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('meeting.join')));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsNothing);
    expect(find.text('joined /j/$code'), findsOneWidget);
  });

  testWidgets('403 says creating is not allowed', (tester) async {
    backend.replies = [FakeBackend.error(403, 'forbidden')];
    await open(tester);
    await tester.enterText(title, 'Sinov');
    await tester.pump();
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(find.text(t.meetings.errors.forbidden), findsOneWidget);
  });
}
