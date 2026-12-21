import 'dart:async';

import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class _Track extends Fake implements MediaStreamTrack {
  bool stopped = false;

  @override
  String? get kind => 'video';

  @override
  Future<void> stop() async => stopped = true;
}

class _Stream extends Fake implements MediaStream {
  _Stream() : track = _Track();

  final _Track track;
  bool disposed = false;

  @override
  List<MediaStreamTrack> getVideoTracks() => [track];

  @override
  List<MediaStreamTrack> getTracks() => [track];

  @override
  Future<void> dispose() async => disposed = true;
}

void main() {
  test('show opens the chosen camera and releases the one before', () async {
    final opened = <_Stream>[];
    final asked = <Map<String, dynamic>>[];
    final preview = RtcDevicePreview(
      open: (constraints) async {
        asked.add(constraints);
        return opened.last;
      },
    );
    opened.add(_Stream());
    await preview.show();
    expect(preview.camera?.renderStream, opened[0]);
    expect((asked[0]['video'] as Map)['facingMode'], 'user');

    opened.add(_Stream());
    await preview.show(deviceId: 'cam-2');
    expect((asked[1]['video'] as Map)['deviceId'], 'cam-2');
    expect(opened[0].track.stopped, isTrue);
    expect(preview.camera?.renderStream, opened[1]);

    await preview.hide();
    expect(preview.camera, isNull);
    expect(opened[1].track.stopped, isTrue);
    preview.dispose();
  });

  test('a camera that cannot be opened is reported, not thrown', () async {
    final preview = RtcDevicePreview(open: (_) async => throw Exception('busy'));
    await preview.show();
    expect(preview.failed, isTrue);
    expect(preview.camera, isNull);
    preview.dispose();
  });

  test('a camera that opens after dispose is released at once', () async {
    final stream = _Stream();
    final opening = Completer<void>();
    final release = Completer<MediaStream>();
    final preview = RtcDevicePreview(
      open: (_) {
        opening.complete();
        return release.future;
      },
    );
    final showing = preview.show();
    await opening.future;
    preview.dispose();
    release.complete(stream);
    await showing;
    expect(stream.track.stopped, isTrue);
    expect(preview.camera, isNull);
  });
}
