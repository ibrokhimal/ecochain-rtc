import 'meeting_state.dart';

/// Public recording job metadata, without storage paths or encryption keys.
class RtcRecordingState {
  /// Recursively freezes one server recording status.
  RtcRecordingState.fromJson(Map<String,dynamic> json):data=RtcMeetingState.fromJson(json).data;
  /// Immutable job representation, also used by archive results.
  final Map<String,dynamic> data;
  /// Recording occurrence identifier.
  String get id=>data['id'] as String;
  /// starting, recording, processing, ready or failed.
  String get status=>data['status'] as String;
  /// Whether encoded media may still be captured.
  bool get isActive=>status=='starting'||status=='recording';
  /// Whether final playback artifacts are being prepared.
  bool get isProcessing=>status=='processing';
}
