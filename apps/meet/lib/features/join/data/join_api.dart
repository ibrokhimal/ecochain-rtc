import 'package:dio/dio.dart';
import 'package:ecochain_meet_app/core/logging/app_logger.dart';
import 'package:ecochain_meet_app/features/join/data/join_failure.dart';
import 'package:ecochain_meet_app/features/join/data/join_response.dart';
import 'package:ecochain_meet_app/features/join/data/meeting_link.dart';
import 'package:ecochain_meet_app/features/join/data/platform/join_platform.dart';
import 'package:ecochain_meet_app/i18n/strings.g.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'join_api.g.dart';

/// Join endpoints of one Meet server (docs/MEETING_LINKS.md §4.2, §4.3).
///
/// Not a retrofit interface on `dioProvider`, on purpose:
/// * that client belongs to `API_BASE_URL`: its headers and auth interceptors
///   must not reach another server, and its logger prints request bodies;
/// * core's `HttpFailure` has no place for `error.code`, the only field the
///   app may act on. Methods throw [JoinFailure] instead.
class JoinApi {
  JoinApi(MeetServer server, {required HttpClientAdapter adapter})
    : _dio = Dio(
        BaseOptions(
          baseUrl: server.origin.toString(),
          connectTimeout: const Duration(seconds: 15),
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
          followRedirects: false,
          contentType: Headers.jsonContentType,
        ),
      )..httpClientAdapter = adapter;

  final Dio _dio;

  /// Joins as a guest.
  Future<JoinResponse> join({required String code, required String name}) =>
      _post('/api/meetings/join', {'code': code, 'name': name}, JoinResponse.fromJson);

  /// A fresh RTC token for the same room and identity.
  Future<String> refreshToken(String rejoinKey) =>
      _post('/api/meetings/token', {'rejoin_key': rejoinKey}, (json) => json['token'] as String);

  Future<T> _post<T>(String path, Map<String, String> body, T Function(Map<String, dynamic> json) parse) async {
    final Response<Object?> response;
    try {
      response = await _dio.post<Object?>(
        path,
        data: body,
        options: Options(headers: {'Accept-Language': LocaleSettings.currentLocale.languageCode}),
      );
    } on DioException catch (e) {
      final failure = _failure(e);
      // Never the exception itself: it can carry the request body.
      logger.warning('$path: $failure, status ${e.response?.statusCode}, ${e.type.name}');
      throw failure;
    }
    try {
      return parse(response.data! as Map<String, dynamic>);
    } catch (e) {
      logger.warning('$path: unexpected answer (${e.runtimeType})');
      throw const JoinFailure(JoinErrorCode.unknown);
    }
  }

  static JoinFailure _failure(DioException e) {
    switch (e.type) {
      case DioExceptionType.badResponse:
        final error = switch (e.response?.data) {
          {'error': final Map<String, dynamic> error} => error,
          _ => const <String, dynamic>{},
        };
        return JoinFailure(
          JoinErrorCode.fromWire(error['code']),
          retryAfter: _retryAfter(e.response?.headers.value('retry-after')),
        );
      case DioExceptionType.connectionError || DioExceptionType.badCertificate:
        return const JoinFailure(JoinErrorCode.connectionFailed);
      case final type when type.name.endsWith('Timeout'):
        return const JoinFailure(JoinErrorCode.timeout);
      // Broken JSON is also reported as `unknown`.
      case _ when e.error is FormatException:
        return const JoinFailure(JoinErrorCode.unknown);
      default:
        return const JoinFailure(JoinErrorCode.connectionFailed);
    }
  }

  /// Seconds or an HTTP date.
  static Duration? _retryAfter(String? value) {
    if (value == null) return null;
    final seconds = int.tryParse(value.trim());
    final wait = seconds != null ? Duration(seconds: seconds) : _parseHttpDate(value)?.difference(DateTime.now());
    return wait == null || wait.isNegative ? null : wait;
  }

  static DateTime? _parseHttpDate(String value) {
    // `HttpDate` is in dart:io, which the web build does not have.
    final match = RegExp(r'^\w{3}, (\d{2}) (\w{3}) (\d{4}) (\d{2}:\d{2}:\d{2}) GMT$').firstMatch(value.trim());
    if (match == null) return null;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final month = '${months.indexOf(match[2]!) + 1}'.padLeft(2, '0');
    return DateTime.tryParse('${match[3]}-$month-${match[1]}T${match[4]}Z');
  }
}

/// Transport of [JoinApi]; tests replace it.
@riverpod
HttpClientAdapter joinHttpAdapter(Ref ref) => createJoinHttpAdapter();

/// One client per server. It is not closed with the provider: a running call
/// keeps it to refresh its token after the join page is gone.
@riverpod
JoinApi joinApi(Ref ref, MeetServer server) => JoinApi(server, adapter: ref.watch(joinHttpAdapterProvider));
