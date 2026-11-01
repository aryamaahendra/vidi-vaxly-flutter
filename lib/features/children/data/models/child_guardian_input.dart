import 'child_guardian.dart';

/// Guardian input payload for child creation (`V1ChildGuardianInput`).
///
/// Can either provide full guardian details to create a new profile,
/// or provide an existing [guardianProfileId] to link to a sibling/existing guardian.
class ChildGuardianInput {
  const ChildGuardianInput({
    required this.relationshipType,
    this.guardianProfileId,
    this.name,
    this.nik,
    this.phone,
    this.address,
    this.wilayahId,
  });

  factory ChildGuardianInput.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'relationshipType': final String relationshipType} => ChildGuardianInput(
        relationshipType: ChildRelationshipType.fromString(relationshipType),
        guardianProfileId: json['guardianProfileId'] as String?,
        name: json['name'] as String?,
        nik: json['nik'] as String?,
        phone: json['phone'] as String?,
        address: json['address'] as String?,
        wilayahId: json['wilayahId'] as String?,
      ),
      _ => throw const FormatException('Failed to parse ChildGuardianInput'),
    };
  }

  final ChildRelationshipType relationshipType;
  final String? guardianProfileId;
  final String? name;
  final String? nik;
  final String? phone;
  final String? address;
  final String? wilayahId;

  Map<String, dynamic> toJson() => {
    'relationshipType': relationshipType.toWire(),
    if (guardianProfileId != null) 'guardianProfileId': guardianProfileId,
    if (name != null) 'name': name,
    if (nik != null) 'nik': nik,
    if (phone != null) 'phone': phone,
    if (address != null) 'address': address,
    if (wilayahId != null) 'wilayahId': wilayahId,
  };
}
