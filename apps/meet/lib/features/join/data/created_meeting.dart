import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:flutter/foundation.dart';

/// Answer of `POST /api/meetings`.
@immutable
class CreatedMeeting {
  const CreatedMeeting({required this.id, required this.link});

  final String id;
  final MeetingLink link;
}
