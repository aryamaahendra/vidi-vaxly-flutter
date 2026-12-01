import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../repositories/overdue_repository.dart';
import 'clinical_events_provider.dart';

/// Fetches the total count of overdue children for the navigation badge.
///
/// Watches [clinicalEpochProvider] so clinical mutations refresh the badge
/// without cross-feature coupling. Auto-retry is disabled per Riverpod 3 rules.
final overdueBadgeCountProvider = FutureProvider<int>((ref) async {
  ref.watch(clinicalEpochProvider);
  final repository = ref.watch(overdueRepositoryProvider);
  final response = await repository.getOverdue(page: 1, pageSize: 1);
  return response.total;
}, retry: (retryCount, error) => null);
