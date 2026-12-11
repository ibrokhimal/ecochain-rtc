import 'dart:async';
import 'dart:io';

import 'package:ecochain_meet_app/features/auth/data/auth_failure.dart';

/// A one-time HTTP server on 127.0.0.1 that waits for `GET /callback`.
class LoopbackReceiver {
  LoopbackReceiver._(this._server);

  final HttpServer _server;

  /// Binds to a free port of the loopback address only.
  static Future<LoopbackReceiver> start() async {
    try {
      return LoopbackReceiver._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));
    } on SocketException {
      throw const AuthFailure(AuthErrorCode.unavailable);
    }
  }

  Uri get redirectUri => Uri(scheme: 'http', host: '127.0.0.1', port: _server.port, path: '/callback');

  /// Query parameters of the first `GET /callback` with [state]. Other paths
  /// answer 404, another state 400; both keep waiting.
  Future<Map<String, String>> waitForCallback({
    required String state,
    required Duration timeout,
    Future<void>? cancel,
  }) {
    final result = Completer<Map<String, String>>();
    void fail(AuthErrorCode code) {
      if (!result.isCompleted) result.completeError(AuthFailure(code));
    }

    final timer = Timer(timeout, () => fail(AuthErrorCode.timedOut));
    unawaited(cancel?.then((_) => fail(AuthErrorCode.cancelled)));
    var answered = false;
    final subscription = _server.listen((request) {
      final response = request.response..headers.set(HttpHeaders.cacheControlHeader, 'no-store');
      final params = request.uri.queryParameters;
      if (request.method != 'GET' || request.uri.path != '/callback') {
        response.statusCode = HttpStatus.notFound;
      } else if (params['state'] != state || answered || result.isCompleted) {
        response.statusCode = HttpStatus.badRequest;
      } else {
        answered = true;
        response
          ..statusCode = HttpStatus.ok
          ..headers.contentType = ContentType.html
          ..write(_donePage);
        // Only once the page is sent: the caller closes the server right after.
        unawaited(
          response.close().whenComplete(() {
            if (!result.isCompleted) result.complete(Map.of(params));
          }),
        );
        return;
      }
      unawaited(response.close());
    });
    return result.future.whenComplete(() {
      timer.cancel();
      unawaited(subscription.cancel());
    });
  }

  Future<void> close() => _server.close(force: true);

  static const _donePage = '''
<!doctype html>
<html><head><meta charset="utf-8"><title>Ecochain Meet</title>
<style>body{font-family:system-ui,sans-serif;display:flex;min-height:90vh;align-items:center;justify-content:center;color:#1f2937}
main{text-align:center;line-height:1.6}</style></head>
<body><main>
<p><b>Kirish yakunlandi.</b> Ecochain Meet ilovasiga qayting.</p>
<p><b>Вход завершён.</b> Вернитесь в приложение Ecochain Meet.</p>
<p><b>Sign-in finished.</b> Return to the Ecochain Meet app.</p>
</main></body></html>
''';
}
