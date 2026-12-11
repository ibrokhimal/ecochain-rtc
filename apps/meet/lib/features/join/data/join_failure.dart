/// Why joining by link failed.
enum JoinErrorCode {
  // Codes of the backend (docs/MEETING_LINKS.md §4.2).
  nameRequired('name_required'),
  loginRequired('login_required'),
  forbidden('forbidden'),
  licenseLimit('license_limit'),
  linkNotFound('link_not_found'),
  notStarted('not_started'),
  linkExpired('link_expired'),
  meetingEnded('meeting_ended'),
  rateLimited('rate_limited'),
  rtcUnavailable('rtc_unavailable'),
  authUnavailable('auth_unavailable'),
  badRequest('bad_request'),

  /// No connection to the server, including a certificate that is not trusted.
  connectionFailed(null),
  timeout(null),

  /// A redirect, an unknown code or an answer that is not the documented JSON.
  unknown(null);

  const JoinErrorCode(this.wire);

  /// `error.code` in the answer, `null` for failures found by the app.
  final String? wire;

  static JoinErrorCode fromWire(Object? code) =>
      values.firstWhere((e) => e.wire != null && e.wire == code, orElse: () => unknown);
}

/// Thrown by `JoinApi`.
class JoinFailure implements Exception {
  const JoinFailure(this.code, {this.retryAfter});

  final JoinErrorCode code;

  /// How long the server asked to wait before the next attempt.
  final Duration? retryAfter;

  @override
  String toString() => 'JoinFailure(${code.name})';
}
