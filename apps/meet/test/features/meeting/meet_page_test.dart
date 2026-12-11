import 'package:ecochain_meet_app/core/storage/preferences.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';
import 'package:ecochain_meet_app/features/meeting/presentation/meet_page.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> pump(WidgetTester tester, MeetPage page) async {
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
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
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
}
