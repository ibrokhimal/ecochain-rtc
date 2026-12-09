import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ecochain_meet_app/core/network/failure.dart';
import 'package:ecochain_meet_app/core/network/safe_call.dart';

void main() {
  test('safeCall wraps data in Ok', () async {
    final result = await safeCall(() async => 42);
    expect(result.dataOrNull, 42);
  });

  test('Dart errors become SystemFailure', () async {
    final result = await safeCall<int>(() async => throw const FormatException('bad json'));
    expect(result.failureOrNull, isA<SystemFailure>());
  });

  test('HTTP 422 becomes HttpFailure with server message', () async {
    final options = RequestOptions(path: '/users');
    final result = await safeCall<int>(
      () async => throw DioException.badResponse(
        statusCode: 422,
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 422,
          data: {
            'message': 'Validation failed',
            'errors': {
              'email': ['Already taken'],
            },
          },
        ),
      ),
    );
    final failure = result.failureOrNull! as HttpFailure;
    expect(failure.statusCode, 422);
    expect(failure.message, 'Validation failed');
    expect(failure.fieldError('email'), 'Already taken');
  });

  test('connection errors are HttpFailure.noConnection', () async {
    final result = await safeCall<int>(
      () async => throw DioException.connectionError(
        requestOptions: RequestOptions(path: '/'),
        reason: 'offline',
      ),
    );
    expect((result.failureOrNull! as HttpFailure).type, HttpFailureType.noConnection);
  });
}
