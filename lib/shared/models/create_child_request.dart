import '../../core/utils/date_utils.dart';
import 'child_guardian.dart';
import 'child_guardian_input.dart';

/// Request body for child registration (`V1CreateChildRequest`).
///
/// Invariants:
/// - Child [wilayahId] must point to a `DESA_KELURAHAN` administrative tier.
/// - If [guardian.wilayahId] is omitted, callers typically default it to the child's [wilayahId].
/// - If the guardian's NIK already exists, server responds with 409 conflict
///   containing `guardianProfileId` in details; client can re-submit with
///   `guardian.guardianProfileId` set.
class CreateChildRequest {
  const CreateChildRequest({
    required this.name,
    required this.dateOfBirth,
    required this.sex,
    required this.wilayahId,
    required this.guardian,
    this.nik,
    this.placeOfBirth,
    this.bloodType,
    this.disability,
    this.contraindicationNotes,
  });

  factory CreateChildRequest.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'name': final String name,
        'dateOfBirth': final String dateOfBirth,
        'sex': final String sex,
        'wilayahId': final String wilayahId,
        'guardian': final Map<String, dynamic> guardian,
      } =>
        CreateChildRequest(
          name: name,
          dateOfBirth: DateTime.parse(dateOfBirth),
          sex: ChildSex.fromString(sex),
          wilayahId: wilayahId,
          guardian: ChildGuardianInput.fromJson(guardian),
          nik: json['nik'] as String?,
          placeOfBirth: json['placeOfBirth'] as String?,
          bloodType: json['bloodType'] != null
              ? ChildBloodType.fromString(json['bloodType'] as String)
              : null,
          disability: json['disability'] as String?,
          contraindicationNotes: json['contraindicationNotes'] as String?,
        ),
      _ => throw const FormatException('Failed to parse CreateChildRequest'),
    };
  }

  final String name;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final String wilayahId;
  final ChildGuardianInput guardian;
  final String? nik;
  final String? placeOfBirth;
  final ChildBloodType? bloodType;
  final String? disability;
  final String? contraindicationNotes;

  Map<String, dynamic> toJson() => {
    'name': name,
    'dateOfBirth': toUtcMidnightIsoString(dateOfBirth),
    'sex': sex.toWire(),
    'wilayahId': wilayahId,
    'guardian': guardian.toJson(),
    if (nik != null) 'nik': nik,
    if (placeOfBirth != null) 'placeOfBirth': placeOfBirth,
    if (bloodType != null) 'bloodType': bloodType!.toWire(),
    if (disability != null) 'disability': disability,
    if (contraindicationNotes != null)
      'contraindicationNotes': contraindicationNotes,
  };
}
