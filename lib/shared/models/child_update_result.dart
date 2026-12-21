import 'child_detail.dart';

/// Result of updating a child record, reporting whether the write was queued
/// into the offline Sync Outbox instead of synced directly to the server.
class ChildUpdateResult {
  const ChildUpdateResult({required this.child, required this.queuedOffline});

  final ChildDetail child;
  final bool queuedOffline;
}
