import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session_provider.dart';
import '../models/child_detail.dart';
import '../repositories/children_repository.dart';
import 'clinical_events_provider.dart';

export '../models/child_detail.dart';
export '../repositories/children_repository.dart'
    show childrenRepositoryProvider, ChildrenRepository, MockChildrenRepository;

// =============================================================================
// Child Detail Provider (Shared across features)
// =============================================================================

/// Child detail provider parametrized by child ID.
/// Auto-retry disabled per Riverpod 3 standards.
final childDetailProvider = FutureProvider.family<ChildDetail, String>((
  ref,
  id,
) async {
  ref.watch(clinicalEpochProvider);
  final session = ref.watch(sessionProvider);
  if (session is! SessionAuthenticated) {
    throw StateError('Cannot fetch child detail when unauthenticated');
  }

  final repository = ref.watch(childrenRepositoryProvider);
  return repository.getChild(id);
}, retry: (retryCount, error) => null);
