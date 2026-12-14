import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/immunization_status.dart';
import '../repositories/immunization_status_repository.dart';
import 'clinical_events_provider.dart';

// =============================================================================
// Immunization Status Providers
// =============================================================================

/// Query parameters for computing live child immunization status.
class ImmunizationStatusQuery {
  const ImmunizationStatusQuery({required this.childId, this.asOf});

  final String childId;
  final DateTime? asOf;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ImmunizationStatusQuery &&
          runtimeType == other.runtimeType &&
          childId == other.childId &&
          asOf == other.asOf;

  @override
  int get hashCode => Object.hash(childId, asOf);
}

/// Computes live immunization status for a child (`GET /api/v1/immunizations/status/{childId}`).
///
/// Supports optional [asOf] date anchor.
/// Auto-retry is disabled (`retry: (retryCount, error) => null`) so network and validation
/// errors surface immediately.
final immunizationStatusProvider = FutureProvider.autoDispose
    .family<ImmunizationStatus, ImmunizationStatusQuery>((ref, query) async {
      ref.watch(clinicalEpochProvider);
      final repository = ref.watch(immunizationStatusRepositoryProvider);
      return repository.getStatus(query.childId, asOf: query.asOf);
    }, retry: (retryCount, error) => null);
