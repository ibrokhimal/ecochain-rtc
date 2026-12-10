import 'package:ecochain_rtc/src/internal/screen_bitrate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';

class _Sender implements RTCRtpSender {
  _Sender({this.fails = false});

  final bool fails;
  final applied = <int?>[];

  @override
  RTCRtpParameters parameters = RTCRtpParameters(encodings: [RTCRtpEncoding(maxBitrate: 1500000, maxFramerate: 15)]);

  @override
  Future<bool> setParameters(RTCRtpParameters parameters) async {
    if (fails) throw 'unsupported';
    expect(parameters.encodings!.single.maxFramerate, 15);
    applied.add(parameters.encodings!.single.maxBitrate);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('lowers and restores the bitrate, never above the maximum', () async {
    final sender = _Sender();
    await limitScreenBitrate(sender, 1500); // Already the start value.
    await limitScreenBitrate(sender, 600);
    await limitScreenBitrate(sender, 600);
    await limitScreenBitrate(sender, 9000);
    expect(sender.applied, [600000, 1500000]);
  });

  test('a platform that refuses does not break sharing', () async {
    await limitScreenBitrate(_Sender(fails: true), 600);
  });
}
