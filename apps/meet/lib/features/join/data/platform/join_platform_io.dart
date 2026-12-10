import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// `dart:io` honours `followRedirects: false` of the request.
HttpClientAdapter createJoinHttpAdapter() => IOHttpClientAdapter();

/// Only the web app leaves for another page; native apps join any server.
void openPage(Uri url) => throw UnsupportedError('web only');
