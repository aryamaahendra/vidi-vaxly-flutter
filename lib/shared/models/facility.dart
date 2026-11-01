import 'user.dart';

/// Health facility entity returned by `GET /api/v1/facilities` and `/api/v1/facilities/my`.
class Facility {
  const Facility({
    required this.id,
    required this.name,
    required this.type,
    this.address,
    this.code,
    this.wilayahId,
    this.wilayah,
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  factory Facility.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'type': final String type,
      } =>
        Facility(
          id: id,
          name: name,
          type: FacilityType.fromString(type),
          address: json['address'] as String?,
          code: json['code'] as String?,
          wilayahId: json['wilayahId'] as String?,
          wilayah: json['wilayah'] is Map<String, dynamic>
              ? FacilityWilayahSummary.fromJson(
                  json['wilayah'] as Map<String, dynamic>,
                )
              : null,
          active: json['active'] as bool? ?? true,
          createdAt: json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'] as String)
              : null,
          updatedAt: json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'] as String)
              : null,
        ),
      _ => throw const FormatException('Failed to parse Facility'),
    };
  }

  /// Unique identifier of the health facility.
  final String id;

  /// Official name of the facility.
  final String name;

  /// Clinical facility category (`POSYANDU` or `PUSKESMAS`).
  final FacilityType type;

  /// Physical street address or location.
  final String? address;

  /// Optional facility administrative code.
  final String? code;

  /// Identifier of the attached catchment Wilayah.
  final String? wilayahId;

  /// Catchment Wilayah summary object.
  final FacilityWilayahSummary? wilayah;

  /// Whether the facility is currently active.
  final bool active;

  /// Timestamp when created on the server.
  final DateTime? createdAt;

  /// Timestamp when last updated on the server.
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.toWire(),
    if (address != null) 'address': address,
    if (code != null) 'code': code,
    if (wilayahId != null) 'wilayahId': wilayahId,
    if (wilayah != null) 'wilayah': wilayah!.toJson(),
    'active': active,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}
