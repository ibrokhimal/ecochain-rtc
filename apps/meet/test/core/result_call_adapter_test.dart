import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecochain_meet_app/core/network/failure.dart';
import 'package:ecochain_meet_app/core/network/result_call_adapter.dart';

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.status, this.body);
  final int status;
  final Object body;

  @override
  Future<ResponseBody> fetch(RequestOptions o, Stream<Uint8List>? s, Future<void>? c) async => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

Future<Map<String, dynamic>> _get(Dio dio) async => (await dio.get<Map<String, dynamic>>('/x')).data!;

void main() {
  Dio dio(int status, Object body) =>
      Dio(BaseOptions(baseUrl: 'https://test/'))..httpClientAdapter = _FakeServer(status, body);

  test('API call success → Ok', () async {
    final result = await ResultCallAdapter<Map<String, dynamic>>().adapt(() => _get(dio(200, {'id': 1})));
    expect(result.dataOrNull, {'id': 1});
  });

  test('API call 404 → Err(HttpFailure), never throws', () async {
    final result = await ResultCallAdapter<Map<String, dynamic>>().adapt(
      () => _get(dio(404, {'message': 'Not found'})),
    );
    expect(result.failureOrNull, isA<HttpFailure>());
    expect((result.failureOrNull! as HttpFailure).statusCode, 404);
  });
}
