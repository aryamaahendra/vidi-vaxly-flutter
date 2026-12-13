import 'child_guardian.dart';
import 'child_list_item.dart';

/// Detailed child record returned by `GET /api/v1/children/{id}`.
class ChildDetail {
  const ChildDetail({
    required this.id,
    required this.name,
    required this.dateOfBirth,
    required this.sex,
    required this.medicalRecordId,
    required this.active,
    required this.wilayah,
    this.nik,
    this.placeOfBirth,
    this.bloodType,
    this.disability,
    this.contraindicationNotes,
    this.createdAt,
    this.updatedAt,
    this.guardians = const [],
    this.version = 1,
    this.clientId,
    this.isProvisional = false,
  });

  factory ChildDetail.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'dateOfBirth': final String dateOfBirth,
        'sex': final String sex,
        'medicalRecordId': final String medicalRecordId,
        'active': final bool active,
        'wilayah': final Map<String, dynamic> wilayah,
      } =>
        ChildDetail(
          id: id,
          name: name,
          dateOfBirth: DateTime.parse(dateOfBirth),
          sex: ChildSex.fromString(sex),
          medicalRecordId: medicalRecordId,
          active: active,
          wilayah: ChildWilayahSummary.fromJson(wilayah),
          nik: json['nik'] as String?,
          placeOfBirth: json['placeOfBirth'] as String?,
          bloodType: json['bloodType'] != null
              ? ChildBloodType.fromString(json['bloodType'] as String)
              : null,
          disability: json['disability'] as String?,
          contraindicationNotes: json['contraindicationNotes'] as String?,
          createdAt: json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'] as String)
              : null,
          updatedAt: json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'] as String)
              : null,
          guardians:
              (json['guardians'] as List<dynamic>?)
                  ?.map(
                    (g) => ChildGuardian.fromJson(g as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          version: (json['version'] as num?)?.toInt() ?? 1,
          clientId: json['clientId'] as String?,
          isProvisional: json['isProvisional'] as bool? ?? false,
        ),
      _ => throw const FormatException('Failed to parse ChildDetail'),
    };
  }

  final String id;
  final String name;
  final DateTime dateOfBirth;
  final ChildSex sex;
  final String medicalRecordId;
  final bool active;
  final ChildWilayahSummary wilayah;
  final String? nik;
  final String? placeOfBirth;
  final ChildBloodType? bloodType;
  final String? disability;
  final String? contraindicationNotes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<ChildGuardian> guardians;
  final int version;
  final String? clientId;
  final bool isProvisional;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'dateOfBirth': dateOfBirth.toIso8601String(),
    'sex': sex.toWire(),
    'medicalRecordId': medicalRecordId,
    'active': active,
    'wilayah': wilayah.toJson(),
    if (nik != null) 'nik': nik,
    if (placeOfBirth != null) 'placeOfBirth': placeOfBirth,
    if (bloodType != null) 'bloodType': bloodType!.toWire(),
    if (disability != null) 'disability': disability,
    if (contraindicationNotes != null)
      'contraindicationNotes': contraindicationNotes,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    'guardians': guardians.map((g) => g.toJson()).toList(),
  };
}
