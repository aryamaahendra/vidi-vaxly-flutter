import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/database_executor.dart';
import '../../../../core/sync/sync_engine.dart';

/// Loads all rows from `sync_outbox` ordered by monotonic `seq`.
///
/// Re-evaluates whenever [syncEngineProvider] changes so the Sync & Conflicts
/// screen stays live.
final syncOutboxItemsProvider = FutureProvider<List<SyncOutboxData>>((
  ref,
) async {
  ref.watch(syncEngineProvider);
  final db = ref.watch(appDatabaseProvider);
  return (db.select(
    db.syncOutbox,
  )..orderBy([(t) => OrderingTerm.asc(t.seq)])).get();
}, retry: (retryCount, error) => null);
