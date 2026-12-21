import 'package:ecochain_meet_app/services/auth_service.dart';

/// Signed in with a fixed access token.
class SignedInAuth extends AuthService {
  SignedInAuth(super.ref);

  @override
  AuthStatus get status => const SignedIn(displayName: 'Aziza Karimova');

  @override
  Future<String?> validAccessToken() async => 'staff-token';
}

/// Signed out; records sign-in attempts.
class SignedOutAuth extends AuthService {
  SignedOutAuth(super.ref);

  int signIns = 0;

  @override
  AuthStatus get status => const SignedOut();

  @override
  Future<void> signIn() async => signIns++;
}
