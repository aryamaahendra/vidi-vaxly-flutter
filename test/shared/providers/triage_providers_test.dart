import 'dart:async';

import 'package:aldol/core/auth/session_provider.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:aldol/shared/models/clinical_triage.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/providers/triage_providers.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_children_repository.dart';

class _ControllableSessionNotifier extends SessionNotifier {
  _ControllableSessionNotifier(this._initial);

  final SessionState _initial;

  @override
  SessionState build() => _initial;

  void emit(SessionState next) => state = next;
}

class _RaceChildrenRepository extends FakeChildrenRepository {
  final Map<String, Completer<TriageLookupOutcome>> pending = {};

  @override
  Future<TriageLookupOutcome> lookupTriageOutcome(String medicalRecordId) {
    final key = medicalRecordId.trim().toUpperCase();
    return pending
        .putIfAbsent(key, () => Completer<TriageLookupOutcome>())
        .future;
  }
}

ClinicalTriage _triage(String id, String mrid) => ClinicalTriage(
  id: id,
  name: 'Child $mrid',
  sex: ChildSex.male,
  dateOfBirth: DateTime(2024, 1, 1),
  medicalRecordId: mrid,
  active: true,
  wilayah: const ChildWilayahSummary(id: 'w1', name: 'Desa A'),
  immunizationStatus: TriageImmunizationStatus(childId: id, dosesCompleted: 1),
);

const _user = CurrentUser(
  id: 'u1',
  name: 'Nurse A',
  email: 'a@example.com',
  role: UserRole.staff,
  status: UserStatus.active,
  facilities: [],
);

void main() {
  test('resets triage state when session changes or logs out', () async {
    final repo = FakeChildrenRepository(triageResult: _triage('c1', 'MR-001'));
    late _ControllableSessionNotifier sessionNotifier;
    final container = ProviderContainer(
      overrides: [
        childrenRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(() {
          sessionNotifier = _ControllableSessionNotifier(
            const SessionAuthenticated(_user),
          );
          return sessionNotifier;
        }),
      ],
    );
    addTearDown(container.dispose);

    // Keep provider alive for the test.
    final sub = container.listen(triageLookupProvider, (_, _) {});
    addTearDown(sub.close);

    await container.read(triageLookupProvider.notifier).lookup('MR-001');
    expect(container.read(triageLookupProvider), isA<TriageLookupFound>());

    sessionNotifier.emit(const SessionUnauthenticated());
    expect(container.read(triageLookupProvider), isA<TriageLookupIdle>());
  });

  test('ignores stale lookup response after newer lookup or reset', () async {
    final repo = _RaceChildrenRepository();
    final container = ProviderContainer(
      overrides: [
        childrenRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(
          () => _ControllableSessionNotifier(const SessionAuthenticated(_user)),
        ),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(triageLookupProvider, (_, _) {});
    addTearDown(sub.close);

    final notifier = container.read(triageLookupProvider.notifier);
    final first = notifier.lookup('MR-OLD');
    final second = notifier.lookup('MR-NEW');

    repo.pending['MR-NEW']!.complete(
      TriageOutcomeFound(_triage('c2', 'MR-NEW')),
    );
    await second;
    expect(
      (container.read(
        triageLookupProvider,
      ) as TriageLookupFound).triage.medicalRecordId,
      'MR-NEW',
    );

    // Late response for MR-OLD must not overwrite MR-NEW.
    repo.pending['MR-OLD']!.complete(
      TriageOutcomeFound(_triage('c1', 'MR-OLD')),
    );
    await first;
    expect(
      (container.read(
        triageLookupProvider,
      ) as TriageLookupFound).triage.medicalRecordId,
      'MR-NEW',
    );

    // Late response after reset must stay idle.
    final third = notifier.lookup('MR-LATE');
    notifier.reset();
    repo.pending['MR-LATE']!.complete(
      TriageOutcomeFound(_triage('c3', 'MR-LATE')),
    );
    await third;
    expect(container.read(triageLookupProvider), isA<TriageLookupIdle>());
  });

  test('propagates isOfflineMiss on local-cache miss', () async {
    final repo = FakeChildrenRepository(triageResult: null)
      ..nextLookupIsOfflineMiss = true;
    final container = ProviderContainer(
      overrides: [
        childrenRepositoryProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(
          () => _ControllableSessionNotifier(const SessionAuthenticated(_user)),
        ),
      ],
    );
    addTearDown(container.dispose);

    final sub = container.listen(triageLookupProvider, (_, _) {});
    addTearDown(sub.close);

    await container.read(triageLookupProvider.notifier).lookup('MR-MISS');
    final state = container.read(triageLookupProvider) as TriageLookupNotFound;
    expect(state.medicalRecordId, 'MR-MISS');
    expect(state.isOfflineMiss, isTrue);
  });
}
