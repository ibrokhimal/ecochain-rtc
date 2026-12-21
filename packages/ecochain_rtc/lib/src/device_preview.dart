import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

import 'participant.dart';

/// The camera before joining: shows the user how they will look, without a
/// session. Render [camera] with `RtcVideoView`.
///
/// Close it before connecting: phones open only one camera at a time.
class RtcDevicePreview extends ChangeNotifier {
  /// Creates a closed preview.
  RtcDevicePreview({Future<MediaStream> Function(Map<String, dynamic> constraints)? open})
    : _open = open ?? navigator.mediaDevices.getUserMedia;

  final Future<MediaStream> Function(Map<String, dynamic> constraints) _open;

  MediaStream? _stream;
  RtcTrack? _camera;
  bool _failed = false;
  bool _disposed = false;

  /// Every call waits for the one before it, so the last request wins.
  Future<void> _queue = Future.value();

  /// The camera, `null` while it is off or could not be opened.
  RtcTrack? get camera => _camera;

  /// Whether the last attempt to open the camera failed (no permission, no
  /// camera, or it is in use).
  bool get failed => _failed;

  /// Opens camera [deviceId] (the platform default when `null`), replacing the
  /// one shown. Does not throw: see [failed].
  Future<void> show({String? deviceId}) => _run(() async {
    await _release();
    try {
      final stream = await _open({
        'audio': false,
        'video': {
          // Browsers need `exact`, or they may open another camera.
          if (deviceId != null) 'deviceId': kIsWeb ? {'exact': deviceId} : deviceId else 'facingMode': 'user',
          'width': 1280,
          'height': 720,
          'frameRate': 25,
        },
      });
      if (_disposed) {
        await _stop(stream);
        return;
      }
      final track = stream.getVideoTracks().firstOrNull;
      _stream = stream;
      _camera = track == null
          ? null
          : RtcTrack(
              id: 'preview-camera',
              source: RtcTrackSource.camera,
              muted: false,
              simulcast: false,
              isLocal: true,
              mediaTrack: track,
              renderStream: stream,
            );
      _failed = track == null;
    } catch (e) {
      debugPrint('ecochain_rtc: preview camera: $e');
      _failed = true;
    }
    _changed();
  });

  /// Turns the camera off; the OS camera light goes out.
  Future<void> hide() => _run(() async {
    await _release();
    _failed = false;
    _changed();
  });

  Future<void> _run(Future<void> Function() action) {
    final next = _queue.then((_) => _disposed ? null : action());
    _queue = next.catchError((_) {});
    return next;
  }

  Future<void> _release() async {
    final stream = _stream;
    _stream = null;
    _camera = null;
    if (stream != null) await _stop(stream);
  }

  static Future<void> _stop(MediaStream stream) async {
    for (final track in stream.getTracks()) {
      await track.stop().catchError((_) {});
    }
    await stream.dispose().catchError((_) {});
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    // Waits for an opening camera, then lets it go.
    unawaited(_queue.then((_) => _release()));
    super.dispose();
  }
}
