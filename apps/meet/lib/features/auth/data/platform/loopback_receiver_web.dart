import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';

/// There is no local server in a browser: login is desktop only.
class LoopbackReceiver {
  LoopbackReceiver._();

  static Future<LoopbackReceiver> start() async => throw const AuthFailure(AuthErrorCode.unavailable);

  Uri get redirectUri => throw UnsupportedError('desktop only');

  Future<Map<String, String>> waitForCallback({
    required String state,
    required Duration timeout,
    Future<void>? cancel,
  }) => throw UnsupportedError('desktop only');

  Future<void> close() async {}
}
