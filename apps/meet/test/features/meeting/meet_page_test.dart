import 'package:ecochain_meet_app/core/storage/preferences.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meet_page.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../auth/fake_auth.dart';

void main() {
  late SignedOutAuth signedOut;

  Future<void> pump(WidgetTester tester, MeetPage page, {bool signedIn = false, String? clipboard}) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.getData') return clipboard == null ? null : {'text': clipboard};
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = (await tester.runAsync(() async {
      final prefs = await SharedPreferences.getInstance();
      await StorageBox.init(prefs, const FlutterSecureStorage());
      await LocaleSettings.setLocale(AppLocale.en);
      return prefs;
    }))!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authServiceProvider.overrideWith((ref) => signedIn ? SignedInAuth(ref) : signedOut = SignedOutAuth(ref)),
        ],
        child: TranslationProvider(
          child: MaterialApp(theme: meetingTheme(), home: page),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('production builds show only the meeting link field, not the developer join form', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: false));
    expect(find.byKey(const Key('link.field')), findsOneWidget);
    expect(find.byType(JoinPanel), findsNothing);
  });

  testWidgets('development builds keep the developer join form', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: true));
    expect(find.byType(JoinPanel), findsOneWidget);
  });

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  testWidgets('signed out on desktop explains how to create meetings and signs in', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: false));
    expect(find.byKey(const Key('home.newMeeting')), findsNothing);
    await tester.tap(find.descendant(of: find.byKey(const Key('home.signInHint')), matching: find.text(t.auth.signIn)));
    await tester.pump();
    expect(signedOut.signIns, 1);
  }, variant: desktop);

  testWidgets('signed in staff gets one big New meeting button', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: false), signedIn: true);
    expect(find.byKey(const Key('home.newMeeting')), findsOneWidget);
    expect(find.byKey(const Key('account.newMeeting')), findsNothing, reason: 'not twice on one page');
    expect(find.byKey(const Key('home.signInHint')), findsNothing);
  }, variant: desktop);

  testWidgets('a meeting link on the clipboard is offered', (tester) async {
    await pump(
      tester,
      const MeetPage(showDevJoin: false),
      clipboard: 'https://meet.ecochain.uz/j/k7Qm2xV9pR4tLw8sZn3bYc',
    );
    expect(find.byKey(const Key('link.copied')), findsOneWidget);
  }, variant: desktop);

  testWidgets('other text on the clipboard is not offered', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: false), clipboard: 'hello');
    expect(find.byKey(const Key('link.copied')), findsNothing);
  }, variant: desktop);

  testWidgets('the language menu switches the app', (tester) async {
    await pump(tester, const MeetPage(showDevJoin: false));
    await tester.tap(find.byKey(const Key('language.menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('language.ru')));
    // Loading the translations is real async work.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(LocaleSettings.currentLocale, AppLocale.ru);
    expect(find.text(AppLocale.ru.translations.meet.headline), findsOneWidget);
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
  });
}
