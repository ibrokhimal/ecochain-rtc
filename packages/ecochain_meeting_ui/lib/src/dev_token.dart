import 'dart:convert';

import 'package:http/http.dart' as http;

/// Fetches a token from the development-only `POST /v1/dev/token` endpoint.
///
/// [signalingUrl] is the WebSocket URL the user typed (`ws://host:7880/v1/rtc`);
/// the HTTP origin is derived from it. Production servers answer 404, which
/// throws a [http.ClientException]: real apps get tokens from their own backend.
///
/// Uses `package:http`, so it works on the web as well as on native platforms.
///
/// ```dart
/// final token = await fetchDevToken(
///   Uri.parse('ws://192.168.1.10:7880/v1/rtc'),
///   room: 'demo', identity: 'alice', name: 'Alice', host: true,
/// );
/// ```
Future<String> fetchDevToken(
  Uri signalingUrl, {
  required String room,
  required String identity,
  String? name,
  bool host = false,
}) async {
  final url = signalingUrl.replace(scheme: signalingUrl.scheme == 'wss' ? 'https' : 'http', path: '/v1/dev/token');
  final response = await http
      .post(
        url,
        headers: {'content-type': 'application/json'},
        body: jsonEncode({'room': room, 'identity': identity, 'name': ?name, 'role': host ? 'host' : 'participant'}),
      )
      .timeout(const Duration(seconds: 5));
  if (response.statusCode != 200) {
    throw http.ClientException('dev token endpoint answered ${response.statusCode}', url);
  }
  return (jsonDecode(response.body) as Map<String, dynamic>)['token'] as String;
}
