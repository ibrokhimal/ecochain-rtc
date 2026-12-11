import 'package:ecochain_meet_app/services/auth_service.dart';

/// Signed in with a fixed access token.
class SignedInAuth extends AuthService {
  SignedInAuth(super.ref);

  @override
  AuthStatus get status => const SignedIn(displayName: 'Aziza Karimova');

  @override
  Future<String?> validAccessToken() async => 'staff-token';
}
