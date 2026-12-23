import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../errors.dart';

/// Records the meeting window to a file on this computer (macOS).
class LocalRecorder {
  /// [onEnded] reports a recording that stopped by itself, with the reason.
  LocalRecorder({required this.onEnded});

  static const _channel = MethodChannel('ecochain_rtc/local_recording');

  /// Whether this platform has a recorder.
  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.macOS;

  /// Called when the platform stopped the recording.
  final void Function(String path, String? error) onEnded;

  String? _path;
  int _attempt = 0;
  bool? _microphone;

  /// The native start or stop that runs last; a new start waits for it.
  Future<void> _native = Future.value();

  /// File being written, if any.
  String? get path => _path;

  /// Records to [path] until [stop].
  Future<void> start(String path, {required bool microphone}) async {
    if (!supported) throw const RtcException(RtcErrorCode.unavailable, 'local recording is not supported here');
    if (_path != null) throw const RtcException(RtcErrorCode.invalidState, 'already recording');
    _path = path;
    _microphone = microphone;
    final previous = _native;
    final done = Completer<void>();
    _native = done.future;
    _channel.setMethodCallHandler((call) async {
      final path = _path;
      if (call.method != 'ended' || path == null) return;
      _path = null;
      onEnded(path, call.arguments as String? ?? 'stopped');
    });
    final attempt = ++_attempt;
    try {
      await previous;
      if (attempt != _attempt || _path == null) {
        throw const RtcException(RtcErrorCode.invalidState, 'stopped before it began');
      }
      await _channel.invokeMethod<void>('start', {'path': path, 'microphone': _microphone});
    } on PlatformException catch (e) {
      // Only this attempt: another recording may have been asked for since.
      if (attempt == _attempt) _path = null;
      throw _error(e);
    } finally {
      done.complete();
    }
  }

  /// What others cannot hear is not recorded.
  void setMicrophone(bool enabled) {
    if (_path == null || _microphone == enabled) return;
    _microphone = enabled;
    _channel.invokeMethod<void>('microphone', {'enabled': enabled}).ignore();
  }

  /// Completes the file; returns its path, or null when not recording.
  Future<String?> stop() async {
    final path = _path;
    if (path == null) return null;
    _path = null;
    // Not after a pending start: stopping is what ends that one.
    final stop = _channel.invokeMethod<void>('stop');
    final previous = _native;
    _native = Future.wait([previous, stop.catchError((_) {})]);
    try {
      await stop;
    } on PlatformException catch (e) {
      throw _error(e);
    }
    return path;
  }

  /// Shows [path] in the file manager.
  static Future<void> reveal(String path) => _channel.invokeMethod<void>('reveal', {'path': path});

  RtcException _error(PlatformException e) => RtcException(switch (e.code) {
    'denied' => RtcErrorCode.permissionDenied,
    'unsupported' => RtcErrorCode.unavailable,
    'busy' => RtcErrorCode.invalidState,
    _ => RtcErrorCode.deviceError,
  }, e.message ?? e.code);
}
