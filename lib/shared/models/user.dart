/// Role classification for user accounts.
enum UserRole {
  admin,
  staff,
  guardian;

  static UserRole fromString(String value) {
    return switch (value.toUpperCase()) {
      'ADMIN' => UserRole.admin,
      'STAFF' => UserRole.staff,
      'GUARDIAN' => UserRole.guardian,
      _ => throw FormatException('Unknown UserRole: $value'),
    };
  }

  String toWire() => name.toUpperCase();
}

/// Status lifecycle for user accounts.
enum UserStatus {
  active,
  inactive,
  suspended;

  static UserStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'ACTIVE' => UserStatus.active,
      'INACTIVE' => UserStatus.inactive,
      'SUSPENDED' => UserStatus.suspended,
      _ => throw FormatException('Unknown UserStatus: $value'),
    };
  }

  String toWire() => name.toUpperCase();
}

/// Facility type for health centers strictly aligned with OpenAPI v1.1.0 (`POSYANDU` and `PUSKESMAS`).
enum FacilityType {
  posyandu,
  puskesmas;

  static FacilityType fromString(String value) {
    return switch (value.toUpperCase()) {
      'POSYANDU' => FacilityType.posyandu,
      'PUSKESMAS' => FacilityType.puskesmas,
      _ => throw FormatException('Unknown FacilityType: $value'),
    };
  }

  String toWire() => name.toUpperCase();
}

/// Wilayah summary attached to a Facility in auth/me response.
class FacilityWilayahSummary {
  const FacilityWilayahSummary({
    required this.id,
    required this.code,
    required this.name,
    this.level,
  });

  factory FacilityWilayahSummary.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'code': final String code,
        'name': final String name,
      } =>
        FacilityWilayahSummary(
          id: id,
          code: code,
          name: name,
          level: json['level'] as String?,
        ),
      _ => throw const FormatException(
        'Failed to parse FacilityWilayahSummary',
      ),
    };
  }

  final String id;
  final String code;
  final String name;
  final String? level;

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    if (level != null) 'level': level,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FacilityWilayahSummary &&
          id == other.id &&
          code == other.code &&
          name == other.name &&
          level == other.level;

  @override
  int get hashCode => Object.hash(id, code, name, level);
}

/// Facility summary assigned to staff members.
class AssignedFacility {
  const AssignedFacility({
    required this.id,
    required this.name,
    required this.type,
    this.address,
    this.code,
    this.wilayahId,
    this.wilayah,
    this.active = true,
  });

  factory AssignedFacility.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'type': final String type,
      } =>
        AssignedFacility(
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
        ),
      _ => throw const FormatException('Failed to parse AssignedFacility'),
    };
  }

  final String id;
  final String name;
  final FacilityType type;
  final String? address;
  final String? code;
  final String? wilayahId;
  final FacilityWilayahSummary? wilayah;
  final bool active;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.toWire(),
    if (address != null) 'address': address,
    if (code != null) 'code': code,
    if (wilayahId != null) 'wilayahId': wilayahId,
    if (wilayah != null) 'wilayah': wilayah!.toJson(),
    'active': active,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssignedFacility &&
          id == other.id &&
          name == other.name &&
          type == other.type &&
          address == other.address &&
          code == other.code &&
          wilayahId == other.wilayahId &&
          wilayah == other.wilayah &&
          active == other.active;

  @override
  int get hashCode =>
      Object.hash(id, name, type, address, code, wilayahId, wilayah, active);
}

/// Authenticated user profile returned by `/api/v1/auth/me`.
class CurrentUser {
  const CurrentUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.facilities = const [],
  });

  factory CurrentUser.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'email': final String email,
        'role': final String role,
        'status': final String status,
      } =>
        CurrentUser(
          id: id,
          name: name,
          email: email,
          role: UserRole.fromString(role),
          status: UserStatus.fromString(status),
          facilities: json['facilities'] is List
              ? (json['facilities'] as List)
                    .whereType<Map<String, dynamic>>()
                    .map(AssignedFacility.fromJson)
                    .toList(growable: false)
              : const [],
        ),
      _ => throw const FormatException('Failed to parse CurrentUser'),
    };
  }

  final String id;
  final String name;
  final String email;
  final UserRole role;
  final UserStatus status;
  final List<AssignedFacility> facilities;

  /// Convenience getter indicating whether the user account is active.
  bool get isActive => status == UserStatus.active;

  /// Check whether user is active and belongs to clinical staff or admin.
  bool get isClinicalEligible =>
      status == UserStatus.active &&
      (role == UserRole.staff || role == UserRole.admin);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.toWire(),
    'status': status.toWire(),
    'facilities': facilities.map((f) => f.toJson()).toList(),
  };

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CurrentUser ||
        id != other.id ||
        name != other.name ||
        email != other.email ||
        role != other.role ||
        status != other.status ||
        facilities.length != other.facilities.length) {
      return false;
    }
    for (var i = 0; i < facilities.length; i++) {
      if (facilities[i] != other.facilities[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode =>
      Object.hash(id, name, email, role, status, Object.hashAll(facilities));
}
