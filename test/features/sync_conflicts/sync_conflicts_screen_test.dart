import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:my_app/app/theme.dart';
import 'package:my_app/core/database/app_database.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/features/sync_conflicts/presentation/views/sync_conflicts_screen.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            userId: 'user-1',
            operationId: 'op-pending-1',
            type: 'create_child',
            status: const Value('pending'),
            payloadJson: jsonEncode({'fullName': 'Ayu Lestari'}),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            userId: 'user-1',
            operationId: 'op-dep-1',
            type: 'create_visit',
            status: const Value('dependency_failed'),
            errorCode: const Value('UPSTREAM_FAILED'),
            errorMessage: const Value('Waiting on child registration'),
            payloadJson: jsonEncode({'visitDate': '2026-12-13'}),
          ),
        );
    await db
        .into(db.syncOutbox)
        .insert(
          SyncOutboxCompanion.insert(
            userId: 'user-1',
            operationId: 'op-conflict-1',
            type: 'update_child',
            status: const Value('conflict'),
            errorCode: const Value('VERSION_CONFLICT'),
            errorMessage: const Value('Record modified on server'),
            payloadJson: jsonEncode({'fullName': 'Budi Santoso'}),
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  for (final width in [400.0, 700.0, 1000.0, 1400.0]) {
    testWidgets('SyncConflictsScreen renders cleanly at ${width.toInt()}px', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: FTheme(
            data: AppTheme.buildForui(ColorThemeId.sage),
            child: const Directionality(
              textDirection: TextDirection.ltr,
              child: SyncConflictsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sync & Conflicts'), findsOneWidget);
      expect(find.text('Register Child · Ayu Lestari'), findsOneWidget);
      expect(find.text('New Visit'), findsOneWidget);
      expect(find.text('Update Child · Budi Santoso'), findsOneWidget);
      expect(find.text('Waiting on Dependency'), findsOneWidget);
      expect(find.text('Conflict'), findsOneWidget);
      expect(
        find.byKey(const Key('sync_conflicts_retry_button')),
        findsOneWidget,
      );
    });
  }
}
