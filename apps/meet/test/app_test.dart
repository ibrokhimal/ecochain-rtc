import 'package:ecochain_meet_app/app.dart';
import 'package:ecochain_meet_app/core/storage/preferences.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows the join form when no meeting is active', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    final prefs = (await tester.runAsync(() async {
      final prefs = await SharedPreferences.getInstance();
      await StorageBox.init(prefs, const FlutterSecureStorage());
      await LocaleSettings.setLocale(AppLocale.uz);
      return prefs;
    }))!;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: TranslationProvider(child: const App()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.descendant(of: find.byType(JoinPanel), matching: find.text('Qöşiliş')), findsOneWidget);
    expect(find.text('Server manzili'), findsOneWidget);
  });

  testWidgets('the desktop app offers staff sign-in on the home page', (tester) async {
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
        child: TranslationProvider(child: const App()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('account.signIn')), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
}
