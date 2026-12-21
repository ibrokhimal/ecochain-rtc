import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:ecochain_meet_app/core/storage/storage.dart';

part 'join_prefs.storage.dart';
part 'join_prefs.g.dart';

/// Choices on the join page, offered again next time.
@LocalStorage('join_prefs')
class _JoinPrefs {
  /// Name a guest typed last.
  String? guestName;

  /// Join with the microphone on.
  bool microphone = true;

  /// Join with the camera on.
  bool camera = true;

  /// Devices picked last (`RtcMediaDevice.id`); the platform default when unset.
  String? microphoneId;
  String? cameraId;
  String? speakerId;
}
