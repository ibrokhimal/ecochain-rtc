import 'package:ecochain_meeting_ui/ecochain_meeting_ui.dart';
import 'package:ecochain_rtc/ecochain_rtc.dart';
import 'package:flutter_test/flutter_test.dart';

RtcMediaDevice _mic(String id, String label) =>
    RtcMediaDevice(id: id, label: label, kind: RtcMediaDeviceKind.microphone);

void main() {
  // What macOS reports with AirPods as the default input.
  final macOS = [
    _mic('default', 'AirPods'),
    _mic('airpods-1', 'AirPods'),
    _mic('airpods-2', 'AirPods'),
    _mic('builtin', 'MacBook Pro Microphone'),
    _mic('iphone', 'iPhone Microphone'),
  ];

  test('a name repeated by the platform shows once, the first one kept', () {
    expect(distinctDevices(macOS, null).map((d) => d.id), ['default', 'builtin', 'iphone']);
  });

  test('the entry in use stays when its name repeats', () {
    expect(distinctDevices(macOS, 'airpods-2').map((d) => d.id), ['airpods-2', 'builtin', 'iphone']);
  });

  test('the same name of another kind is not merged', () {
    final devices = [
      _mic('a', 'AirPods'),
      const RtcMediaDevice(id: 'b', label: 'AirPods', kind: RtcMediaDeviceKind.speaker),
    ];
    expect(distinctDevices(devices, null), devices);
  });

  test('devices without a name are all kept', () {
    final devices = [_mic('a', ''), _mic('b', '')];
    expect(distinctDevices(devices, null), devices);
  });
}
