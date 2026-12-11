import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/presentation/widgets/account_bar.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_meet_app/services/auth_service.dart';
import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// An auth service whose status the test sets.
class ScriptedAuth extends AuthService {
  ScriptedAuth(super.ref);

  AuthStatus current = const SignedOut();
  AuthFailure? signInError;
  final calls = <String>[];

  @override
  AuthStatus get status => current;

  void go(AuthStatus next) {
    current = next;
    notifyListeners();
  }

  @override
  Future<void> signIn() async {
    calls.add('signIn');
    if (signInError case final error?) throw error;
  }

  @override
  void cancelSignIn() => calls.add('cancel');

  @override
  Future<void> signOut() async {
    calls.add('signOut');
    go(const SignedOut());
  }
}

void main() {
  late ScriptedAuth auth;

  Future<void> pump(WidgetTester tester, {AuthStatus status = const SignedOut()}) async {
    await tester.runAsync(() => LocaleSettings.setLocale(AppLocale.en));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authServiceProvider.overrideWith((ref) => auth = ScriptedAuth(ref)..current = status),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: meetingTheme(),
            home: Scaffold(appBar: AppBar(actions: const [AccountBar()])),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final desktop = TargetPlatformVariant.only(TargetPlatform.macOS);

  testWidgets('signed out shows Sign in, which starts the login', (tester) async {
    await pump(tester);
    await tester.tap(find.text(t.auth.signIn));
    await tester.pump();
    expect(auth.calls, ['signIn']);
    expect(find.text(t.meetings.newMeeting), findsNothing);
  }, variant: desktop);

  testWidgets('while signing in it waits and can be cancelled', (tester) async {
    await pump(tester, status: const SigningIn());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text(t.auth.cancel));
    expect(auth.calls, ['cancel']);
  }, variant: desktop);

  testWidgets('restoring a saved login shows no Cancel', (tester) async {
    await pump(tester, status: const SigningIn(restoring: true));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text(t.auth.cancel), findsNothing);
  }, variant: desktop);

  testWidgets('signed in shows the name, New meeting and Sign out', (tester) async {
    await pump(tester, status: const SignedIn(displayName: 'Aziza Karimova'));
    expect(find.text('Aziza Karimova'), findsOneWidget);
    expect(find.text(t.meetings.newMeeting), findsOneWidget);

    await tester.tap(find.text('Aziza Karimova'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(t.auth.signOut));
    await tester.pumpAndSettle();

    expect(auth.calls, ['signOut']);
    expect(find.text(t.auth.signIn), findsOneWidget);
  }, variant: desktop);

  testWidgets('a login system that does not answer is explained', (tester) async {
    await pump(tester);
    auth.signInError = const AuthFailure(AuthErrorCode.unavailable);
    await tester.tap(find.text(t.auth.signIn));
    await tester.pump();
    expect(find.text(t.auth.errors.unavailable), findsOneWidget);
  }, variant: desktop);

  testWidgets('an ended session says so once', (tester) async {
    await pump(tester, status: const SignedIn(displayName: 'Aziza'));
    auth.go(const SignedOut(expired: true));
    await tester.pump();
    expect(find.text(t.auth.sessionExpired), findsOneWidget);
  }, variant: desktop);

  testWidgets('nothing is shown off the desktop', (tester) async {
    await pump(tester);
    expect(find.text(t.auth.signIn), findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
