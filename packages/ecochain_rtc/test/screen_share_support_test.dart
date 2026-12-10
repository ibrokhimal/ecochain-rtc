import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only desktop apps list sources; desktop browsers use their own picker', () {
    for (final platform in [TargetPlatform.macOS, TargetPlatform.windows, TargetPlatform.linux]) {
      expect(RtcScreenShareSupport.of(web: false, platform: platform), RtcScreenShareSupport.appPicker);
      expect(RtcScreenShareSupport.of(web: true, platform: platform), RtcScreenShareSupport.browserPicker);
    }
    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      for (final web in [true, false]) {
        expect(RtcScreenShareSupport.of(web: web, platform: platform), RtcScreenShareSupport.unsupported);
      }
    }
  });
}
