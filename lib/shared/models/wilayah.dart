/// Four-tier administrative level for Indonesian regions.
enum WilayahLevel {
  provinsi,
  kabupatenKota,
  kecamatan,
  desaKelurahan;

  static WilayahLevel fromString(String value) {
    return switch (value.trim().toUpperCase()) {
      'PROVINSI' => WilayahLevel.provinsi,
      'KABUPATEN_KOTA' => WilayahLevel.kabupatenKota,
      'KECAMATAN' => WilayahLevel.kecamatan,
      'DESA_KELURAHAN' => WilayahLevel.desaKelurahan,
      _ => throw FormatException('Unknown WilayahLevel: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      WilayahLevel.provinsi => 'PROVINSI',
      WilayahLevel.kabupatenKota => 'KABUPATEN_KOTA',
      WilayahLevel.kecamatan => 'KECAMATAN',
      WilayahLevel.desaKelurahan => 'DESA_KELURAHAN',
    };
  }
}

/// Recursive ancestor representation returned in `V1WilayahParentResponse`.
class WilayahParent {
  const WilayahParent({
    required this.id,
    required this.name,
    this.level,
    this.parentId,
    this.parent,
  });

  factory WilayahParent.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => WilayahParent(
        id: id,
        name: name,
        level: json['level'] != null
            ? WilayahLevel.fromString(json['level'] as String)
            : null,
        parentId: json['parentId'] as String?,
        parent: json['parent'] is Map<String, dynamic>
            ? WilayahParent.fromJson(json['parent'] as Map<String, dynamic>)
            : null,
      ),
      _ => throw const FormatException('Failed to parse WilayahParent'),
    };
  }

  /// Unique identifier of the ancestor region.
  final String id;

  /// Name of the ancestor region.
  final String name;

  /// Administrative tier level if present.
  final WilayahLevel? level;

  /// Identifier of the parent's parent if present.
  final String? parentId;

  /// Next recursive ancestor in the chain.
  final WilayahParent? parent;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (level != null) 'level': level!.toWire(),
    if (parentId != null) 'parentId': parentId,
    if (parent != null) 'parent': parent!.toJson(),
  };
}

/// Indonesian regional administrative region model returned by `GET /api/v1/wilayah`.
///
/// Follows four-tier hierarchy: `PROVINSI` -> `KABUPATEN_KOTA` -> `KECAMATAN` -> `DESA_KELURAHAN`.
/// Per ADR 0002, child registration and facility attachments enforce leaf level `DESA_KELURAHAN`.
class Wilayah {
  const Wilayah({
    required this.id,
    required this.level,
    required this.code,
    required this.name,
    this.parentId,
    this.parent,
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  factory Wilayah.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'level': final String level,
        'code': final String code,
        'name': final String name,
      } =>
        Wilayah(
          id: id,
          level: WilayahLevel.fromString(level),
          code: code,
          name: name,
          parentId: json['parentId'] as String?,
          parent: json['parent'] is Map<String, dynamic>
              ? WilayahParent.fromJson(json['parent'] as Map<String, dynamic>)
              : null,
          active: json['active'] as bool? ?? true,
          createdAt: json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'] as String)
              : null,
          updatedAt: json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'] as String)
              : null,
        ),
      _ => throw const FormatException('Failed to parse Wilayah'),
    };
  }

  /// Unique identifier of the Wilayah record.
  final String id;

  /// Tier classification (`PROVINSI`, `KABUPATEN_KOTA`, `KECAMATAN`, `DESA_KELURAHAN`).
  final WilayahLevel level;

  /// Administrative regional code (e.g., `72.01.01.2001`).
  final String code;

  /// Official name of the administrative territory.
  final String name;

  /// Immediate parent region ID, null for `PROVINSI`.
  final String? parentId;

  /// Recursive ancestor chain used to resolve full 4-tier hierarchy.
  final WilayahParent? parent;

  /// Whether this administrative region is active.
  final bool active;

  /// Timestamp when created on the server.
  final DateTime? createdAt;

  /// Timestamp when last updated on the server.
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'level': level.toWire(),
    'code': code,
    'name': name,
    if (parentId != null) 'parentId': parentId,
    if (parent != null) 'parent': parent!.toJson(),
    'active': active,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}
