import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';

part 'last_meeting.storage.dart';
part 'last_meeting.g.dart';

/// The meeting joined last by link, offered on the home page to go back to
/// after leaving or losing the connection, also after the app was closed.
@LocalStorage('last_meeting')
class _LastMeeting {
  /// Meeting link (`MeetingLink.uri`); `null` when there is nothing to offer.
  String? link;

  /// Name of the meeting; empty when it has none.
  String title = '';

  /// When the call started.
  DateTime? joinedAt;
}
