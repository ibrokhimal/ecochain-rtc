import 'package:flutter/foundation.dart';

/// How the user picks what to share on this platform.
enum RtcScreenShareSupport {
  /// The app lists displays and windows (`RtcSession.listScreenSources`) and
  /// passes the chosen id: macOS, Windows and Linux apps.
  appPicker,

  /// The browser shows its own picker. Start the share without a source id;
  /// sources cannot be listed.
  browserPicker,

  /// Screen sharing is not available: Android, iOS and mobile browsers.
  unsupported;

  /// Support on [platform], in a browser when [web] is set.
  static RtcScreenShareSupport of({required bool web, required TargetPlatform platform}) => switch (platform) {
    TargetPlatform.macOS || TargetPlatform.windows || TargetPlatform.linux => web ? browserPicker : appPicker,
    TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => unsupported,
  };
}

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
