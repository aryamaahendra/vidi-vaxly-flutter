import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Architecture Boundary Verification', () {
    test('0 cross-feature imports under lib/features/', () {
      final featuresDir = Directory('lib/features');
      expect(featuresDir.existsSync(), isTrue);

      final violations = <String>[];
      final featureDirs = featuresDir
          .listSync()
          .whereType<Directory>()
          .map((d) => d.uri.pathSegments.reversed.elementAt(1))
          .toList();

      for (final entity in featuresDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;

        // Current feature folder
        // path is like lib/features/auth/presentation/login_page.dart
        final pathSegments = entity.uri.pathSegments;
        final featuresIdx = pathSegments.indexOf('features');
        if (featuresIdx == -1 || featuresIdx + 1 >= pathSegments.length) {
          continue;
        }
        final currentFeature = pathSegments[featuresIdx + 1];

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].trim();
          if (!line.startsWith('import ') && !line.startsWith('export ')) {
            continue;
          }
          for (final feature in featureDirs) {
            if (feature == currentFeature) continue;
            // Matches package:my_app/features/<feature>/ or relative ../../<feature>/
            final crossFeaturePackage = 'features/$feature/';
            if (line.contains(crossFeaturePackage)) {
              violations.add(
                '${entity.path}:${i + 1} cross-imports feature "$feature": $line',
              );
            }
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Features must NEVER import other features directly! '
            'Violations found:\n${violations.join('\n')}',
      );
    });

    test('0 imports of lib/features/ under lib/shared/', () {
      final sharedDir = Directory('lib/shared');
      expect(sharedDir.existsSync(), isTrue);

      final violations = <String>[];
      for (final entity in sharedDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].trim();
          if (!line.startsWith('import ') && !line.startsWith('export ')) {
            continue;
          }
          if (line.contains('features/')) {
            violations.add('${entity.path}:${i + 1} imports features: $line');
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'lib/shared/ must NEVER import lib/features/! '
            'Violations found:\n${violations.join('\n')}',
      );
    });

    test('0 raw Dio or HTTP status code references in presentation views and widgets', () {
      final presentationDir = Directory('lib/features');
      expect(presentationDir.existsSync(), isTrue);

      final violations = <String>[];

      for (final entity in presentationDir.listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;

        // Only check files in views/ or widgets/ folders
        final normalizedPath = entity.path.replaceAll(r'\', '/');
        final isViewOrWidget =
            normalizedPath.contains('/presentation/views/') ||
            normalizedPath.contains('/presentation/widgets/');
        if (!isViewOrWidget) continue;

        final lines = entity.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          final trimmed = line.trim();

          // Ignore comments
          if (trimmed.startsWith('//') || trimmed.startsWith('/*')) continue;

          // Check for raw Dio imports or usages
          if (trimmed.startsWith('import ') &&
              trimmed.contains('package:dio')) {
            violations.add('${entity.path}:${i + 1} imports raw Dio: $trimmed');
          }
          if (trimmed.contains(RegExp(r'\bDioException\b')) ||
              trimmed.contains(RegExp(r'\bDio\b')) ||
              trimmed.contains(RegExp(r'\bResponse<'))) {
            violations.add(
              '${entity.path}:${i + 1} references Dio directly: $trimmed',
            );
          }

          // Check for raw HTTP status code references (e.g. statusCode == 401, statusCode == 200, etc.)
          // Presentation should consume domain models and AppExceptions / failure states, not HTTP status codes.
          if (RegExp(r'\b(statusCode|status_code)\b').hasMatch(trimmed) ||
              RegExp(r'==\s*(200|201|400|401|403|404|409|422|500)\b')
                  .hasMatch(trimmed)) {
            violations.add(
              '${entity.path}:${i + 1} contains raw HTTP status code logic: $trimmed',
            );
          }
        }
      }

      expect(
        violations,
        isEmpty,
        reason:
            'Presentation views and widgets must not reference raw Dio or HTTP status codes! '
            'Violations found:\n${violations.join('\n')}',
      );
    });
  });
}
