import 'dart:convert';
import 'dart:io';

/// A tiny OIDC provider on 127.0.0.1: discovery, token and logout endpoints.
class FakeOidcServer {
  FakeOidcServer._(this._server);

  final HttpServer _server;

  /// Form bodies of requests to the token endpoint, in order.
  final tokenRequests = <Map<String, String>>[];

  /// Form bodies of requests to the logout endpoint.
  final logoutRequests = <Map<String, String>>[];

  /// Next answers of the token endpoint; the last one repeats.
  List<(int, Object)> tokenReplies = [(200, tokens())];

  /// `issuer` written into the discovery document; defaults to [issuer].
  String? advertisedIssuer;

  static Future<FakeOidcServer> start() async {
    final fake = FakeOidcServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    fake._server.listen(fake._handle);
    return fake;
  }

  Uri get issuer => Uri.parse('http://127.0.0.1:${_server.port}/realms/test');

  Future<void> close() => _server.close(force: true);

  /// A token response; `name` goes into the ID token.
  static Map<String, Object> tokens({
    String access = 'access-1',
    String? refresh = 'refresh-1',
    int expiresIn = 600,
    String? name = 'Aziza Karimova',
  }) => {
    'access_token': access,
    'expires_in': expiresIn,
    'refresh_token': ?refresh,
    'token_type': 'Bearer',
    if (name != null) 'id_token': idToken({'name': name, 'preferred_username': 'aziza'}),
  };

  static String idToken(Map<String, Object> claims) {
    String part(Object json) => base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '');
    return '${part({'alg': 'RS256'})}.${part(claims)}.signature';
  }

  Future<void> _handle(HttpRequest request) async {
    final path = request.uri.path;
    final base = issuer.path;
    final response = request.response;
    if (path == '$base/.well-known/openid-configuration') {
      _json(response, 200, {
        'issuer': advertisedIssuer ?? issuer.toString(),
        'authorization_endpoint': '$issuer/protocol/openid-connect/auth',
        'token_endpoint': '$issuer/protocol/openid-connect/token',
        'end_session_endpoint': '$issuer/protocol/openid-connect/logout',
      });
      return;
    }
    final form = Uri.splitQueryString(await utf8.decodeStream(request));
    if (path == '$base/protocol/openid-connect/token') {
      tokenRequests.add(form);
      final (status, body) = tokenReplies.length > 1 ? tokenReplies.removeAt(0) : tokenReplies.single;
      _json(response, status, body);
    } else if (path == '$base/protocol/openid-connect/logout') {
      logoutRequests.add(form);
      response.statusCode = 204;
      await response.close();
    } else {
      response.statusCode = 404;
      await response.close();
    }
  }

  static void _json(HttpResponse response, int status, Object body) {
    response
      ..statusCode = status
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    response.close();
  }
}
