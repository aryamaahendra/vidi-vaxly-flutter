import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../models/clinical_triage.dart';
import '../models/paginated_children.dart';
import '../repositories/children_repository.dart';
import 'clinical_events_provider.dart';

// =============================================================================
// Triage Lookup Provider & Sealed State
// =============================================================================

/// State outcome of a clinical triage lookup by Medical Record ID.
sealed class TriageLookupState {
  const TriageLookupState();
}

/// Initial or reset state before any lookup is executed.
final class TriageLookupIdle extends TriageLookupState {
  const TriageLookupIdle();
}

/// Lookup in progress.
final class TriageLookupLoading extends TriageLookupState {
  const TriageLookupLoading(this.medicalRecordId);
  final String medicalRecordId;
}

/// Scanned child resolved successfully with enriched triage summary.
final class TriageLookupFound extends TriageLookupState {
  const TriageLookupFound(this.triage);
  final ClinicalTriage triage;
}

/// Scanned Medical Record ID was not found (either confirmed 404 or missing from
/// the local cache while offline).
final class TriageLookupNotFound extends TriageLookupState {
  const TriageLookupNotFound(
    this.medicalRecordId, {
    this.isOfflineMiss = false,
  });
  final String medicalRecordId;
  final bool isOfflineMiss;
}

/// Network or server error occurred during triage lookup.
final class TriageLookupError extends TriageLookupState {
  const TriageLookupError({
    required this.message,
    this.error,
    this.medicalRecordId,
  });

  final String message;
  final Object? error;
  final String? medicalRecordId;
}

/// Notifier executing and managing triage lookups by Medical Record ID.
///
/// Scoped to the active [sessionProvider] so logout or account switches reset
/// lookup state, and guarded by [_requestSeq] so late responses never overwrite
/// a newer scan or a reset.
class TriageLookupNotifier extends Notifier<TriageLookupState> {
  int _requestSeq = 0;

  @override
  TriageLookupState build() {
    ref.watch(sessionProvider);
    _requestSeq++;
    return const TriageLookupIdle();
  }

  /// Looks up clinical triage data for [medicalRecordId], normalizing input.
  Future<void> lookup(String medicalRecordId) async {
    final trimmed = medicalRecordId.trim().toUpperCase();
    final seq = ++_requestSeq;

    if (trimmed.isEmpty) {
      state = const TriageLookupIdle();
      return;
    }

    state = TriageLookupLoading(trimmed);

    try {
      final repository = ref.read(childrenRepositoryProvider);
      final outcome = await repository.lookupTriageOutcome(trimmed);
      if (!ref.mounted || seq != _requestSeq) return;

      state = switch (outcome) {
        TriageOutcomeFound(:final triage) => TriageLookupFound(triage),
        TriageOutcomeNotFound(:final isOfflineMiss) => TriageLookupNotFound(
          trimmed,
          isOfflineMiss: isOfflineMiss,
        ),
      };
    } catch (e) {
      if (!ref.mounted || seq != _requestSeq) return;
      state = TriageLookupError(
        message: e.toString(),
        error: e,
        medicalRecordId: trimmed,
      );
    }
  }

  /// Resets state back to [TriageLookupIdle] and invalidates in-flight lookups.
  void reset() {
    _requestSeq++;
    state = const TriageLookupIdle();
  }
}

final triageLookupProvider =
    NotifierProvider<TriageLookupNotifier, TriageLookupState>(
      TriageLookupNotifier.new,
    );

// =============================================================================
// Recent Children Provider
// =============================================================================

/// Fetches the recent children (page: 1, pageSize: 5) for quick triage lookup.
/// Scoped to [sessionProvider]; auto-retry disabled per Riverpod 3 standards.
final recentChildrenProvider = FutureProvider<PaginatedChildren>((ref) async {
  ref.watch(clinicalEpochProvider);
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch recent children when unauthenticated');
  }
  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getChildren(page: 1, pageSize: 5);
}, retry: (retryCount, error) => null);
