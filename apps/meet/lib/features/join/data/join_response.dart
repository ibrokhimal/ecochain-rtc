import 'package:freezed_annotation/freezed_annotation.dart';

part 'join_response.freezed.dart';
part 'join_response.g.dart';

/// Answer of `POST /api/meetings/join`.
// No generated toString: tokens and keys must not reach logs.
@Freezed(toStringOverride: false)
abstract class JoinResponse with _$JoinResponse {
  const factory JoinResponse({
    required JoinedMeeting meeting,
    required JoinedParticipant participant,
    required RtcAccess rtc,

    /// Secret for `POST /api/meetings/token`, valid on the same server only.
    required String rejoinKey,
  }) = _JoinResponse;

  factory JoinResponse.fromJson(Map<String, dynamic> json) => _$JoinResponseFromJson(json);
}

@freezed
abstract class JoinedMeeting with _$JoinedMeeting {
  const factory JoinedMeeting({required String id, @Default('') String title}) = _JoinedMeeting;

  factory JoinedMeeting.fromJson(Map<String, dynamic> json) => _$JoinedMeetingFromJson(json);
}

@freezed
abstract class JoinedParticipant with _$JoinedParticipant {
  const factory JoinedParticipant({required String identity, required String role}) = _JoinedParticipant;

  factory JoinedParticipant.fromJson(Map<String, dynamic> json) => _$JoinedParticipantFromJson(json);
}

@Freezed(toStringOverride: false)
abstract class RtcAccess with _$RtcAccess {
  /// [expiresAt] is in Unix seconds.
  const factory RtcAccess({required Uri url, required String token, required int expiresAt}) = _RtcAccess;

  factory RtcAccess.fromJson(Map<String, dynamic> json) => _$RtcAccessFromJson(json);
}
