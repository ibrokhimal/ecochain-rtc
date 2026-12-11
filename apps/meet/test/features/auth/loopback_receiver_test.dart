import 'dart:async';
import 'dart:io';

import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';
import 'package:ecochain_meet_app/features/auth/data/loopback_receiver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late LoopbackReceiver receiver;

  setUp(() async => receiver = await LoopbackReceiver.start());
  tearDown(() => receiver.close());

  Future<int> get(Uri url) async {
    final http = HttpClient();
    try {
      final response = await (await http.getUrl(url)).close();
      await response.drain<void>();
      return response.statusCode;
    } finally {
      http.close();
    }
  }

  Uri at(String path, [Map<String, String>? query]) =>
      receiver.redirectUri.replace(path: path, queryParameters: query);

  test('redirectUri is on 127.0.0.1 with a free port', () {
    expect(receiver.redirectUri.scheme, 'http');
    expect(receiver.redirectUri.host, '127.0.0.1');
    expect(receiver.redirectUri.port, greaterThan(0));
    expect(receiver.redirectUri.path, '/callback');
  });

  test('a wrong state answers 400 and keeps waiting; the right one completes', () async {
    final wait = receiver.waitForCallback(state: 'good', timeout: const Duration(seconds: 5));

    expect(await get(at('/callback', {'code': 'x', 'state': 'bad'})), 400);
    expect(await get(at('/favicon.ico')), 404);
    expect(await get(at('/callback', {'code': 'c1', 'state': 'good'})), 200);

    expect(await wait, {'code': 'c1', 'state': 'good'});
  });

  test('timeout fails with timedOut', () async {
    await expectLater(
      receiver.waitForCallback(state: 's', timeout: const Duration(milliseconds: 50)),
      throwsA(isA<AuthFailure>().having((e) => e.code, 'code', AuthErrorCode.timedOut)),
    );
  });

  test('cancel fails with cancelled', () async {
    final cancel = Completer<void>()..complete();
    await expectLater(
      receiver.waitForCallback(state: 's', timeout: const Duration(seconds: 5), cancel: cancel.future),
      throwsA(isA<AuthFailure>().having((e) => e.code, 'code', AuthErrorCode.cancelled)),
    );
  });

  test('binds only to the loopback address', () async {
    final others = (await NetworkInterface.list(type: InternetAddressType.IPv4))
        .expand((i) => i.addresses)
        .where((a) => !a.isLoopback);
    for (final address in others) {
      final url = Uri(scheme: 'http', host: address.address, port: receiver.redirectUri.port, path: '/callback');
      await expectLater(get(url), throwsA(isA<SocketException>()));
    }
  });
}
