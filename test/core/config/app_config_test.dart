import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/config/app_config.dart';

void main() {
  group('AppConfig.validateForStartup', () {
    test('allows default localhost config when not in release mode', () {
      expect(
        () => AppConfig.validateForStartup(
          isRelease: false,
          baseUrl: 'http://localhost:3090',
          mockAuth: true,
        ),
        returnsNormally,
      );
    });

    test('rejects USE_MOCK_AUTH=true in release mode', () {
      expect(
        () => AppConfig.validateForStartup(
          isRelease: true,
          baseUrl: 'https://api.vidivaxly.example',
          mockAuth: true,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('rejects cleartext http:// URL in release mode', () {
      expect(
        () => AppConfig.validateForStartup(
          isRelease: true,
          baseUrl: 'http://api.vidivaxly.example',
          mockAuth: false,
        ),
        throwsA(isA<StateError>()),
      );
    });

    for (final host in ['localhost', '127.0.0.1', '[::1]', '10.0.2.2']) {
      test('rejects local host $host even with https in release mode', () {
        expect(
          () => AppConfig.validateForStartup(
            isRelease: true,
            baseUrl: 'https://$host:3090',
            mockAuth: false,
          ),
          throwsA(isA<StateError>()),
        );
      });
    }

    test('rejects invalid URL in release mode', () {
      expect(
        () => AppConfig.validateForStartup(
          isRelease: true,
          baseUrl: 'not a url',
          mockAuth: false,
        ),
        throwsA(isA<StateError>()),
      );
    });

    test('allows valid https production URL with mockAuth=false', () {
      expect(
        () => AppConfig.validateForStartup(
          isRelease: true,
          baseUrl: 'https://api.vidivaxly.example',
          mockAuth: false,
        ),
        returnsNormally,
      );
    });
  });
}
