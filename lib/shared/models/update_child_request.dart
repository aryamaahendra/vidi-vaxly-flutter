import '../../core/utils/date_utils.dart';
import 'child_guardian.dart';

/// Request body for updating child demographic info (`V1UpdateChildRequest`).
class UpdateChildRequest {
  const UpdateChildRequest({
    this.name,
    this.nik,
    this.placeOfBirth,
    this.dateOfBirth,
    this.sex,
    this.bloodType,
    this.disability,
    this.contraindicationNotes,
    this.wilayahId,
  });

  factory UpdateChildRequest.fromJson(Map<String, dynamic> json) {
    return UpdateChildRequest(
      name: json['name'] as String?,
      nik: json['nik'] as String?,
      placeOfBirth: json['placeOfBirth'] as String?,
      dateOfBirth: json['dateOfBirth'] != null
          ? DateTime.tryParse(json['dateOfBirth'] as String)
          : null,
      sex: json['sex'] != null
          ? ChildSex.fromString(json['sex'] as String)
          : null,
      bloodType: json['bloodType'] != null
          ? ChildBloodType.fromString(json['bloodType'] as String)
          : null,
      disability: json['disability'] as String?,
      contraindicationNotes: json['contraindicationNotes'] as String?,
      wilayahId: json['wilayahId'] as String?,
    );
  }

  final String? name;
  final String? nik;
  final String? placeOfBirth;
  final DateTime? dateOfBirth;
  final ChildSex? sex;
  final ChildBloodType? bloodType;
  final String? disability;
  final String? contraindicationNotes;
  final String? wilayahId;

  Map<String, dynamic> toJson() => {
    if (name != null) 'name': name,
    if (nik != null) 'nik': nik,
    if (placeOfBirth != null) 'placeOfBirth': placeOfBirth,
    if (dateOfBirth != null)
      'dateOfBirth': toUtcMidnightIsoString(dateOfBirth!),
    if (sex != null) 'sex': sex!.toWire(),
    if (bloodType != null) 'bloodType': bloodType!.toWire(),
    if (disability != null) 'disability': disability,
    if (contraindicationNotes != null)
      'contraindicationNotes': contraindicationNotes,
    if (wilayahId != null) 'wilayahId': wilayahId,
  };
}
