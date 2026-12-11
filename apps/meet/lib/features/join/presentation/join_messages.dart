import 'package:ecochain_meet_app/core/network/failure_message.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';

/// Text for an error of `JoinLinkController`. The server's own message is
/// never shown: only its code is part of the contract.
String joinErrorMessage(Translations t, Object error) => switch (error) {
  JoinFailure(:final code) => switch (code) {
    JoinErrorCode.nameRequired => t.join.errors.nameRequired,
    JoinErrorCode.loginRequired => t.join.errors.loginRequired,
    JoinErrorCode.forbidden => t.join.errors.forbidden,
    JoinErrorCode.licenseLimit => t.join.errors.licenseLimit,
    JoinErrorCode.linkNotFound => t.join.errors.linkNotFound,
    JoinErrorCode.notStarted => t.join.errors.notStarted,
    JoinErrorCode.linkExpired => t.join.errors.linkExpired,
    JoinErrorCode.meetingEnded => t.join.errors.meetingEnded,
    JoinErrorCode.rateLimited => t.join.errors.rateLimited,
    JoinErrorCode.rtcUnavailable => t.join.errors.rtcUnavailable,
    JoinErrorCode.authUnavailable => t.join.errors.authUnavailable,
    JoinErrorCode.badRequest => t.join.errors.badRequest,
    JoinErrorCode.connectionFailed => t.join.errors.connectionFailed,
    JoinErrorCode.timeout => t.join.errors.timeout,
    JoinErrorCode.unknown => t.join.errors.unknown,
  },
  RtcException(code: RtcErrorCode.roomEnded) => t.join.errors.meetingEnded,
  RtcException(code: RtcErrorCode.roomFull) => t.join.errors.roomFull,
  RtcException() => t.join.errors.rtcFailed,
  _ => error.userMessage,
};

/// Why the last call ended.
String endReasonMessage(Translations t, RtcDisconnectReason reason) => switch (reason) {
  RtcDisconnectReason.left => t.join.ended.left,
  RtcDisconnectReason.roomEnded => t.join.errors.meetingEnded,
  RtcDisconnectReason.removed => t.join.ended.removed,
  RtcDisconnectReason.replacedByOtherSession => t.join.ended.replaced,
  RtcDisconnectReason.unauthorized => t.join.ended.unauthorized,
  RtcDisconnectReason.roomFull => t.join.errors.roomFull,
  RtcDisconnectReason.roomNotFound ||
  RtcDisconnectReason.networkFailed ||
  RtcDisconnectReason.error => t.join.ended.connectionLost,
};
