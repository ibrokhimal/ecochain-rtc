import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';

part 'auth.storage.dart';
part 'auth.g.dart';

/// Staff login that survives a restart. The access token is never saved.
@LocalStorage('auth')
class _Auth {
  /// Refresh token of the login system (Keychain / Credential Manager).
  @secure
  String? refreshToken;
}
