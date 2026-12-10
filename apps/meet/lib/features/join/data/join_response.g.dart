// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'join_response.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_JoinResponse _$JoinResponseFromJson(Map<String, dynamic> json) =>
    _JoinResponse(
      meeting: JoinedMeeting.fromJson(json['meeting'] as Map<String, dynamic>),
      participant: JoinedParticipant.fromJson(
        json['participant'] as Map<String, dynamic>,
      ),
      rtc: RtcAccess.fromJson(json['rtc'] as Map<String, dynamic>),
      rejoinKey: json['rejoin_key'] as String,
    );

Map<String, dynamic> _$JoinResponseToJson(_JoinResponse instance) =>
    <String, dynamic>{
      'meeting': instance.meeting,
      'participant': instance.participant,
      'rtc': instance.rtc,
      'rejoin_key': instance.rejoinKey,
    };

_JoinedMeeting _$JoinedMeetingFromJson(Map<String, dynamic> json) =>
    _JoinedMeeting(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
    );

Map<String, dynamic> _$JoinedMeetingToJson(_JoinedMeeting instance) =>
    <String, dynamic>{'id': instance.id, 'title': instance.title};

_JoinedParticipant _$JoinedParticipantFromJson(Map<String, dynamic> json) =>
    _JoinedParticipant(
      identity: json['identity'] as String,
      role: json['role'] as String,
    );

Map<String, dynamic> _$JoinedParticipantToJson(_JoinedParticipant instance) =>
    <String, dynamic>{'identity': instance.identity, 'role': instance.role};

_RtcAccess _$RtcAccessFromJson(Map<String, dynamic> json) => _RtcAccess(
  url: Uri.parse(json['url'] as String),
  token: json['token'] as String,
  expiresAt: (json['expires_at'] as num).toInt(),
);

Map<String, dynamic> _$RtcAccessToJson(_RtcAccess instance) =>
    <String, dynamic>{
      'url': instance.url.toString(),
      'token': instance.token,
      'expires_at': instance.expiresAt,
    };
