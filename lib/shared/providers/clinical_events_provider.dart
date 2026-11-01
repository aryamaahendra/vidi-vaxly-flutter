import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Global clinical mutation epoch notifier used to notify cross-feature
/// providers (such as child details, children rosters, and visits) to refresh
/// without direct cross-feature coupling.
class ClinicalEpochNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void notifyMutation() {
    state++;
  }
}

final clinicalEpochProvider = NotifierProvider<ClinicalEpochNotifier, int>(
  ClinicalEpochNotifier.new,
);
