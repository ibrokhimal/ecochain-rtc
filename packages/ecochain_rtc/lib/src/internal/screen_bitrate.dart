import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Highest screen bitrate, the start value of every share. Matches
/// `SCREEN_KBPS` in `server/src/sfu/layers.rs`.
const maxScreenKbps = 1500;

/// Applies the limit of a `track.bitrate` event to the screen sender. A
/// platform that refuses keeps its bitrate; sharing goes on.
Future<void> limitScreenBitrate(RTCRtpSender sender, int kbps) async {
  try {
    final parameters = sender.parameters;
    final encodings = parameters.encodings;
    if (encodings == null || encodings.isEmpty) return;
    final bitrate = kbps.clamp(1, maxScreenKbps) * 1000;
    if (encodings.every((e) => e.maxBitrate == bitrate)) return;
    for (final encoding in encodings) {
      encoding.maxBitrate = bitrate;
    }
    await sender.setParameters(parameters);
  } catch (error) {
    debugPrint('ecochain_rtc: cannot limit the screen bitrate: $error');
  }
}
