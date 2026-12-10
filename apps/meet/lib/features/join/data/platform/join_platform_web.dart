import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:web/web.dart' as web;

HttpClientAdapter createJoinHttpAdapter() => _FetchAdapter();

void openPage(Uri url) => web.window.location.assign(url.toString());

/// Dio's browser adapter uses XMLHttpRequest, which always follows redirects
/// and would repeat the body (code, rejoin key) to another server. `fetch`
/// can refuse them.
class _FetchAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final abort = web.AbortController();
    unawaited(cancelFuture?.whenComplete(() => abort.abort()));
    final body = BytesBuilder(copy: false);
    if (requestStream != null) await requestStream.forEach(body.add);
    final headers = web.Headers();
    options.headers.forEach((name, value) {
      // Browsers set the length themselves.
      if (name.toLowerCase() != Headers.contentLengthHeader) headers.set(name, '$value');
    });

    Future<ResponseBody> send() async {
      final response = await web.window
          .fetch(
            options.uri.toString().toJS,
            web.RequestInit(
              method: options.method,
              headers: headers,
              body: body.isEmpty ? null : body.takeBytes().toJS,
              redirect: 'error',
              credentials: 'omit',
              referrerPolicy: 'no-referrer',
              signal: abort.signal,
            ),
          )
          .toDart;
      final bytes = (await response.arrayBuffer().toDart).toDart.asUint8List();
      return ResponseBody.fromBytes(
        bytes,
        response.status,
        headers: {
          for (final name in [Headers.contentTypeHeader, 'retry-after'])
            if (response.headers.get(name) case final value?) name: [value],
        },
      );
    }

    final timeout = options.receiveTimeout ?? const Duration(seconds: 30);
    try {
      return await send().timeout(timeout);
    } on TimeoutException {
      abort.abort();
      throw DioException.receiveTimeout(timeout: timeout, requestOptions: options);
    } catch (e) {
      throw DioException.connectionError(requestOptions: options, reason: 'fetch failed', error: e);
    }
  }

  @override
  void close({bool force = false}) {}
}
