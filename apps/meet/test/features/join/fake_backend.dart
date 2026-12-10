import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

const code = 'k7Qm2xV9pR4tLw8sZn3bYc';

const joinJson = {
  'meeting': {'id': 'mt_81', 'title': 'Haftalik yig‘ilish'},
  'participant': {'identity': 'guest:5f0c2a9e-1c1b-4a57-9d0e-0d6a3f1b7c22', 'role': 'participant'},
  'rtc': {'url': 'wss://rtc2.ecochain.uz/v1/rtc', 'token': 'first-token', 'expires_at': 1796900000},
  'rejoin_key': 'secret-rejoin-key',
};

typedef FakeReply = (int status, Object? body, Map<String, String> headers);

/// Answers requests of the join API without a network.
class FakeBackend implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  /// Answers in order; the last one repeats.
  List<FakeReply> replies = [ok(joinJson)];

  static FakeReply ok(Object? body) => (200, body, const {});

  static FakeReply error(int status, String code, {Map<String, String> headers = const {}}) => (
    status,
    {
      'error': {'code': code, 'message': 'server text for $code'},
    },
    headers,
  );

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? body, Future<void>? cancelFuture) async {
    requests.add(options);
    final (status, data, headers) = replies.length > 1 ? replies.removeAt(0) : replies.single;
    return ResponseBody.fromString(
      data is String ? data : jsonEncode(data),
      status,
      headers: {
        Headers.contentTypeHeader: [data is String ? 'text/html' : Headers.jsonContentType],
        for (final MapEntry(:key, :value) in headers.entries) key: [value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
