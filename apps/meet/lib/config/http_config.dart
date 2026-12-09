import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

abstract final class HttpConfig {
  static Map<String, Object> headers(Ref ref) => {};

  static List<Interceptor> interceptors(Ref ref, Dio dio) => [];
}
