import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/app_exception.dart';

void main() {
  group('AppException.fromApiV1Error', () {
    test(
      'Parses 409 duplicate guardian NIK conflict with guardianProfileId',
      () {
        final payload = {
          'error': {
            'code': 'CONFLICT',
            'message': 'Guardian with this NIK already registered',
            'details': {'guardianProfileId': 'gp_cm987654'},
          },
        };

        final exception = AppException.fromApiV1Error(payload, statusCode: 409);

        expect(exception.code, AppErrorCode.conflict);
        expect(exception.statusCode, 409);
        expect(exception.rawCode, 'CONFLICT');
        expect(exception.message, 'Guardian with this NIK already registered');
        expect(exception.conflictingGuardianProfileId, 'gp_cm987654');
        expect(exception.conflictingMedicalRecordId, isNull);
      },
    );

    test('Parses 409 duplicate child NIK conflict with medicalRecordId', () {
      final payload = {
        'error': {
          'code': 'CONFLICT',
          'message': 'Child with this NIK already registered',
          'details': {'medicalRecordId': 'IMN-2024-00042'},
        },
      };

      final exception = AppException.fromApiV1Error(payload, statusCode: 409);

      expect(exception.code, AppErrorCode.conflict);
      expect(exception.statusCode, 409);
      expect(exception.rawCode, 'CONFLICT');
      expect(exception.message, 'Child with this NIK already registered');
      expect(exception.conflictingMedicalRecordId, 'IMN-2024-00042');
      expect(exception.conflictingGuardianProfileId, isNull);
    });

    test('Parses 400 validation error', () {
      final payload = {
        'error': {
          'code': 'VALIDATION_ERROR',
          'message': 'Invalid input data',
          'details': [
            {'field': 'name', 'message': 'Name is required'},
          ],
        },
      };

      final exception = AppException.fromApiV1Error(payload, statusCode: 400);

      expect(exception.code, AppErrorCode.validationError);
      expect(exception.statusCode, 400);
      expect(exception.message, 'Invalid input data');
      expect(exception.details, isA<List<dynamic>>());
    });

    test('Parses 404 not found error', () {
      final payload = {
        'error': {'code': 'NOT_FOUND', 'message': 'Child record not found'},
      };

      final exception = AppException.fromApiV1Error(payload, statusCode: 404);

      expect(exception.code, AppErrorCode.notFound);
      expect(exception.statusCode, 404);
      expect(exception.message, 'Child record not found');
    });
  });

  group('AppException.fromDio', () {
    test('Translates connection error into networkError', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.connectionError,
      );

      final appException = AppException.fromDio(dioException);
      expect(appException.code, AppErrorCode.networkError);
      expect(
        appException.message,
        'No internet connection. Please check your network and try again.',
      );
    });

    test('Translates timeouts into networkError', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/test'),
        type: DioExceptionType.receiveTimeout,
      );

      final appException = AppException.fromDio(dioException);
      expect(appException.code, AppErrorCode.networkError);
    });

    test('Translates 404 with custom notFoundMessage', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 404,
        ),
        type: DioExceptionType.badResponse,
      );

      final appException = AppException.fromDio(
        dioException,
        notFoundMessage: 'Facility not found',
      );
      expect(appException.code, AppErrorCode.notFound);
      expect(appException.statusCode, 404);
      expect(appException.message, 'Facility not found');
    });

    test('Translates structured ApiV1Error response body', () {
      final dioException = DioException(
        requestOptions: RequestOptions(path: '/test'),
        response: Response(
          requestOptions: RequestOptions(path: '/test'),
          statusCode: 400,
          data: {
            'error': {
              'code': 'VALIDATION_ERROR',
              'message': 'Field is required',
            },
          },
        ),
        type: DioExceptionType.badResponse,
      );

      final appException = AppException.fromDio(dioException);
      expect(appException.code, AppErrorCode.validationError);
      expect(appException.message, 'Field is required');
    });
  });
}
