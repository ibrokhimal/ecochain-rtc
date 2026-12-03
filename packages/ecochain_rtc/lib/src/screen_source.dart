import 'dart:typed_data';

/// One native capture source. UI need not import flutter_webrtc.
class RtcScreenSource {
  /// Creates a capture source description.
  const RtcScreenSource({required this.id, required this.name, required this.isWindow, this.thumbnail});
  /// Opaque native capture identifier.
  final String id;
  /// Display or window title.
  final String name;
  /// True for an application window, false for a display.
  final bool isWindow;
  /// JPEG preview, absent when the platform cannot provide one.
  final Uint8List? thumbnail;
}
