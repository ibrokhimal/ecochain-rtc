import 'package:flutter_webrtc/flutter_webrtc.dart';

/// Plays remote audio in browsers.
///
/// A browser plays a received audio track only through a media element; on
/// its own the track is decoded to nothing. flutter_webrtc's web renderer
/// creates a hidden `<audio>` element for a stream with audio and can route
/// it with `setSinkId`, so each remote audio track gets a renderer of its own
/// (never shown as a widget). Native platforms play remote audio themselves.
class RemoteAudio {
  final _sinks = <String, ({RTCVideoRenderer renderer, MediaStream stream})>{};

  /// Output device for every sink, `null` for the system default.
  String? _output;

  /// Starts playing [track], replacing an earlier one with the same id.
  Future<void> attach(String trackId, MediaStreamTrack track) async {
    await detach(trackId);
    final stream = await createLocalMediaStream('a-$trackId');
    await stream.addTrack(track);
    final renderer = RTCVideoRenderer();
    await renderer.initialize();
    renderer.srcObject = stream;
    // The renderer mutes streams made with createLocalMediaStream (it takes
    // them for our own microphone); this one is somebody else's voice.
    renderer.muted = false;
    _sinks[trackId] = (renderer: renderer, stream: stream);
    final output = _output;
    if (output != null) await renderer.audioOutput(output);
  }

  /// Stops playing the track [trackId].
  Future<void> detach(String trackId) async {
    final sink = _sinks.remove(trackId);
    if (sink == null) return;
    sink.renderer.srcObject = null;
    await sink.renderer.dispose().catchError((_) {});
    await sink.stream.dispose().catchError((_) {});
  }

  /// Routes all current and future sinks to [deviceId]. Returns `false`
  /// when the browser cannot route audio (no `setSinkId`, unknown device);
  /// the previous output then stays.
  Future<bool> setOutput(String deviceId) async {
    for (final sink in _sinks.values) {
      if (!await sink.renderer.audioOutput(deviceId)) {
        // An empty id is the system default.
        for (final s in _sinks.values) {
          await s.renderer.audioOutput(_output ?? '');
        }
        return false;
      }
    }
    _output = deviceId;
    return true;
  }

  /// Stops all sinks.
  Future<void> clear() async {
    for (final id in _sinks.keys.toList()) {
      await detach(id);
    }
  }
}
