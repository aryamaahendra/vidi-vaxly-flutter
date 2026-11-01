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

/// Facility type for health centers.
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

/// Administrative region level in Indonesia.
enum WilayahLevel {
  provinsi,
  kabupatenKota,
  kecamatan,
  desaKelurahan;

  static WilayahLevel fromString(String value) {
    return switch (value.toUpperCase()) {
      'PROVINSI' => WilayahLevel.provinsi,
      'KABUPATEN_KOTA' => WilayahLevel.kabupatenKota,
      'KECAMATAN' => WilayahLevel.kecamatan,
      'DESA_KELURAHAN' => WilayahLevel.desaKelurahan,
      _ => throw FormatException('Unknown WilayahLevel: $value'),
    };
  }

  String toWire() => switch (this) {
    WilayahLevel.provinsi => 'PROVINSI',
    WilayahLevel.kabupatenKota => 'KABUPATEN_KOTA',
    WilayahLevel.kecamatan => 'KECAMATAN',
    WilayahLevel.desaKelurahan => 'DESA_KELURAHAN',
  };
}

/// Wilayah summary attached to a Facility.
class FacilityWilayahSummary {
  const FacilityWilayahSummary({
    required this.id,
    required this.code,
    required this.name,
    required this.level,
  });

  factory FacilityWilayahSummary.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'code': final String code,
        'name': final String name,
        'level': final String level,
      } =>
        FacilityWilayahSummary(
          id: id,
          code: code,
          name: name,
          level: WilayahLevel.fromString(level),
        ),
      _ => throw const FormatException(
        'Failed to parse FacilityWilayahSummary',
      ),
    };
  }

  final String id;
  final String code;
  final String name;
  final WilayahLevel level;

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'level': level.toWire(),
  };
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
          facilities: switch (json['facilities']) {
            final List<dynamic> list =>
              list
                  .whereType<Map<String, dynamic>>()
                  .map(AssignedFacility.fromJson)
                  .toList(),
            _ => const [],
          },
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

  bool get isActive => status == UserStatus.active;
  bool get isClinicalEligible =>
      isActive && (role == UserRole.staff || role == UserRole.admin);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.toWire(),
    'status': status.toWire(),
    'facilities': facilities.map((f) => f.toJson()).toList(),
  };
}

/// Request payload for signing in with email and password.
class SignInEmailRequest {
  const SignInEmailRequest({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

/// Response payload from `/api/auth/sign-in/email`.
class SignInResponse {
  const SignInResponse({required this.token, required this.user});

  factory SignInResponse.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'token': final String token,
        'user': final Map<String, dynamic> userJson,
      } =>
        SignInResponse(token: token, user: CurrentUser.fromJson(userJson)),
      _ => throw const FormatException('Failed to parse SignInResponse'),
    };
  }

  final String token;
  final CurrentUser user;

  Map<String, dynamic> toJson() => {'token': token, 'user': user.toJson()};
}

/// Server health response payload from `/api/health`.
class HealthResponse {
  const HealthResponse({
    required this.status,
    required this.timestamp,
    required this.uptime,
  });

  factory HealthResponse.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'status': final String status,
        'timestamp': final String timestamp,
        'uptime': final num uptime,
      } =>
        HealthResponse(
          status: status,
          timestamp: DateTime.parse(timestamp),
          uptime: uptime.toDouble(),
        ),
      _ => throw const FormatException('Failed to parse HealthResponse'),
    };
  }

  final String status;
  final DateTime timestamp;
  final double uptime;

  Map<String, dynamic> toJson() => {
    'status': status,
    'timestamp': timestamp.toIso8601String(),
    'uptime': uptime,
  };
}
