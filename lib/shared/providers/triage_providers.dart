import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Scanned Medical Record ID does not exist in registry (404).
final class TriageLookupNotFound extends TriageLookupState {
  const TriageLookupNotFound(this.medicalRecordId);
  final String medicalRecordId;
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
class TriageLookupNotifier extends Notifier<TriageLookupState> {
  @override
  TriageLookupState build() => const TriageLookupIdle();

  /// Looks up clinical triage data for [medicalRecordId], normalizing input.
  Future<void> lookup(String medicalRecordId) async {
    final trimmed = medicalRecordId.trim().toUpperCase();
    if (trimmed.isEmpty) {
      state = const TriageLookupIdle();
      return;
    }

    state = TriageLookupLoading(trimmed);

    try {
      final repository = ref.read(childrenRepositoryProvider);
      final triage = await repository.lookupTriage(trimmed);

      if (triage == null) {
        state = TriageLookupNotFound(trimmed);
      } else {
        state = TriageLookupFound(triage);
      }
    } catch (e) {
      state = TriageLookupError(
        message: e.toString(),
        error: e,
        medicalRecordId: trimmed,
      );
    }
  }

  /// Resets state back to [TriageLookupIdle].
  void reset() {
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
/// Auto-retry disabled per Riverpod 3 standards.
final recentChildrenProvider = FutureProvider<PaginatedChildren>((ref) async {
  ref.watch(clinicalEpochProvider);
  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getChildren(page: 1, pageSize: 5);
}, retry: (retryCount, error) => null);
