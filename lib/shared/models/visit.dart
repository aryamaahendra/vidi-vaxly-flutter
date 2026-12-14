import 'growth_measurement.dart';
import 'immunization_record.dart';
import 'kipi_report.dart';

/// Status of a clinical visit encounter.
enum VisitStatus {
  uncommitted,
  committed;

  static VisitStatus fromString(String value) {
    return switch (value.toUpperCase()) {
      'COMMITTED' => VisitStatus.committed,
      'UNCOMMITTED' => VisitStatus.uncommitted,
      _ => throw FormatException('Unknown VisitStatus: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      VisitStatus.uncommitted => 'UNCOMMITTED',
      VisitStatus.committed => 'COMMITTED',
    };
  }
}

/// Facility summary inside a visit response.
class VisitFacility {
  const VisitFacility({required this.id, required this.name});

  factory VisitFacility.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => VisitFacility(
        id: id,
        name: name,
      ),
      _ => throw const FormatException('Failed to parse VisitFacility'),
    };
  }

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// User summary (recordedBy / committedBy) inside a visit response.
class VisitUser {
  const VisitUser({required this.id, required this.name});

  factory VisitUser.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => VisitUser(
        id: id,
        name: name,
      ),
      _ => throw const FormatException('Failed to parse VisitUser'),
    };
  }

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// Clinical visit encounter entity representing `V1VisitResponse`.
class Visit {
  const Visit({
    required this.id,
    required this.childId,
    required this.facilityId,
    required this.recordedById,
    required this.status,
    required this.active,
    required this.visitDate,
    required this.recordedAt,
    required this.createdAt,
    required this.updatedAt,
    required this.facility,
    required this.recordedBy,
    this.committedAt,
    this.committedById,
    this.committedBy,
    this.temperature,
    this.isDateEstimated = false,
    this.idempotencyKey,
    this.immunizations = const [],
    this.growthMeasurement,
    this.kipiReports = const [],
    this.version = 1,
    this.clientId,
  });

  factory Visit.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'childId': final String childId,
        'facilityId': final String facilityId,
        'recordedById': final String recordedById,
        'status': final String statusStr,
        'active': final bool active,
        'visitDate': final String visitDateStr,
        'recordedAt': final String recordedAtStr,
        'createdAt': final String createdAtStr,
        'updatedAt': final String updatedAtStr,
        'facility': final Map<String, dynamic> facilityMap,
        'recordedBy': final Map<String, dynamic> recordedByMap,
      } =>
        Visit(
          id: id,
          childId: childId,
          facilityId: facilityId,
          recordedById: recordedById,
          status: VisitStatus.fromString(statusStr),
          active: active,
          visitDate: DateTime.parse(visitDateStr),
          recordedAt: DateTime.parse(recordedAtStr),
          createdAt: DateTime.parse(createdAtStr),
          updatedAt: DateTime.parse(updatedAtStr),
          facility: VisitFacility.fromJson(facilityMap),
          recordedBy: VisitUser.fromJson(recordedByMap),
          committedAt: json['committedAt'] != null
              ? DateTime.tryParse(json['committedAt'] as String)
              : null,
          committedById: json['committedById'] as String?,
          committedBy: json['committedBy'] is Map<String, dynamic>
              ? VisitUser.fromJson(json['committedBy'] as Map<String, dynamic>)
              : null,
          temperature: json['temperature'] != null
              ? (json['temperature'] as num).toDouble()
              : null,
          isDateEstimated: json['isDateEstimated'] as bool? ?? false,
          idempotencyKey: json['idempotencyKey'] as String?,
          immunizations:
              (json['immunizations'] as List<dynamic>?)
                  ?.map(
                    (e) =>
                        ImmunizationRecord.fromJson(e as Map<String, dynamic>),
                  )
                  .toList() ??
              const [],
          growthMeasurement: json['growthMeasurement'] is Map<String, dynamic>
              ? GrowthMeasurement.fromJson(
                  json['growthMeasurement'] as Map<String, dynamic>,
                )
              : null,
          kipiReports:
              (json['kipiReports'] as List<dynamic>?)
                  ?.map((e) => KipiReport.fromJson(e as Map<String, dynamic>))
                  .toList() ??
              const [],
          version: (json['version'] as num?)?.toInt() ?? 1,
          clientId: json['clientId'] as String?,
        ),
      _ => throw const FormatException('Failed to parse Visit'),
    };
  }

  /// Unique identifier of the visit encounter.
  final String id;

  /// Identifier of the child who attended the encounter.
  final String childId;

  /// Identifier of the facility where encounter took place.
  final String facilityId;

  /// Identifier of the user who recorded the visit.
  final String recordedById;

  /// Current status (`UNCOMMITTED` or `COMMITTED`).
  final VisitStatus status;

  /// Timestamp when encounter was committed, if finalized.
  final DateTime? committedAt;

  /// Identifier of user who committed the visit, if finalized.
  final String? committedById;

  /// User summary of who committed the visit.
  final VisitUser? committedBy;

  /// Whether the encounter record is active.
  final bool active;

  /// Clinical date of the encounter.
  final DateTime visitDate;

  /// Timestamp when encounter was recorded in system.
  final DateTime recordedAt;

  /// Body temperature in Celsius (e.g., 36.8).
  final double? temperature;

  /// Whether the visit date was approximated.
  final bool isDateEstimated;

  /// Client-provided UUIDv4 for idempotent creation retry.
  final String? idempotencyKey;

  /// Timestamp when created.
  final DateTime createdAt;

  /// Timestamp when last modified.
  final DateTime updatedAt;

  /// Health facility details for this visit.
  final VisitFacility facility;

  /// Healthcare worker who recorded this visit.
  final VisitUser recordedBy;

  /// Vaccines administered during this visit.
  final List<ImmunizationRecord> immunizations;

  /// Anthropometric growth measurements taken during this visit.
  final GrowthMeasurement? growthMeasurement;

  /// KIPI adverse events reported during this visit.
  final List<KipiReport> kipiReports;

  /// Optimistic concurrency version from the server.
  final int version;

  /// Client-generated UUIDv4 for offline-created visits.
  final String? clientId;

  bool get isCommitted => status == VisitStatus.committed;
  bool get isDraft => status == VisitStatus.uncommitted;
  bool get isLocalOnly => clientId != null && id == clientId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'childId': childId,
    'facilityId': facilityId,
    'recordedById': recordedById,
    'status': status.toWire(),
    if (committedAt != null) 'committedAt': committedAt!.toIso8601String(),
    if (committedById != null) 'committedById': committedById,
    if (committedBy != null) 'committedBy': committedBy!.toJson(),
    'active': active,
    'visitDate': visitDate.toIso8601String(),
    'recordedAt': recordedAt.toIso8601String(),
    if (temperature != null) 'temperature': temperature,
    'isDateEstimated': isDateEstimated,
    if (idempotencyKey != null) 'idempotencyKey': idempotencyKey,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'facility': facility.toJson(),
    'recordedBy': recordedBy.toJson(),
    'immunizations': immunizations.map((e) => e.toJson()).toList(),
    if (growthMeasurement != null)
      'growthMeasurement': growthMeasurement!.toJson(),
    'kipiReports': kipiReports.map((e) => e.toJson()).toList(),
    'version': version,
    if (clientId != null) 'clientId': clientId,
  };
}
