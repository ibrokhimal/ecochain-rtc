/// Why signing in, refreshing or signing out did not work.
enum AuthErrorCode {
  /// The user cancelled the wait in the app.
  cancelled,

  /// No answer from the browser in time.
  timedOut,

  /// The login system answered with an error (the user refused, or a bad request).
  denied,

  /// The session of the login system is over: sign in again.
  invalidGrant,

  /// No connection, a server error, or no browser to open.
  unavailable,

  /// An answer that is not what OIDC defines, or from another issuer.
  invalidResponse,
}

/// A failure of the login flow. Carries no tokens or codes.
class AuthFailure implements Exception {
  const AuthFailure(this.code);

  final AuthErrorCode code;

  @override
  String toString() => 'AuthFailure(${code.name})';
}
