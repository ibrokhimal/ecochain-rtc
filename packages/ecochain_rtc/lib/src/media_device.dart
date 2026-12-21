import 'package:flutter/foundation.dart';

/// What a [RtcMediaDevice] is.
enum RtcMediaDeviceKind {
  /// A microphone.
  microphone,

  /// A camera.
  camera,

  /// Where other participants are heard: speakers, headphones, the phone's
  /// earpiece or loudspeaker.
  speaker,
}

/// One microphone, camera or speaker the platform reports. UI need not import
/// flutter_webrtc.
@immutable
class RtcMediaDevice {
  /// Creates a device description.
  const RtcMediaDevice({required this.id, required this.label, required this.kind});

  /// Opaque platform identifier; pass it to `RtcSession.selectMicrophone`,
  /// `RtcSession.selectCamera` or `RtcSession.selectSpeaker`.
  ///
  /// Phones use fixed ids for their outputs: `speaker`, `earpiece`,
  /// `bluetooth` and `wired-headset` on Android; `Speaker` (loudspeaker) and
  /// the route's port UID on iOS.
  final String id;

  /// Name the platform gives the device. Browsers return an empty label
  /// until the page has been granted access to that kind of device.
  final String label;

  /// Microphone, camera or speaker.
  final RtcMediaDeviceKind kind;

  @override
  bool operator ==(Object other) => other is RtcMediaDevice && other.id == id && other.kind == kind;

  @override
  int get hashCode => Object.hash(id, kind);
}
