import 'child_detail.dart';

/// Sealed class representing the outcome of a child registration request (`POST /api/v1/children`).
sealed class ChildRegistrationResult {
  const ChildRegistrationResult();
}

/// Registration succeeded with created [child].
final class ChildRegistrationSuccess extends ChildRegistrationResult {
  const ChildRegistrationSuccess(this.child);
  final ChildDetail child;
}

/// Registration failed due to duplicate guardian NIK.
///
/// Provides [guardianProfileId] for interactive confirmation to link
/// the existing guardian profile.
final class ChildRegistrationGuardianConflict extends ChildRegistrationResult {
  const ChildRegistrationGuardianConflict({
    required this.guardianProfileId,
    required this.message,
  });

  final String guardianProfileId;
  final String message;
}

/// Registration failed due to duplicate child NIK.
///
/// Provides [medicalRecordId] to navigate directly to the existing child.
final class ChildRegistrationDuplicateNikConflict
    extends ChildRegistrationResult {
  const ChildRegistrationDuplicateNikConflict({
    required this.medicalRecordId,
    required this.message,
  });

  final String medicalRecordId;
  final String message;
}
