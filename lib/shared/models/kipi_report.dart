/// Reaction type summary inside a KIPI report response.
class KipiReactionType {
  const KipiReactionType({required this.id, required this.name});

  factory KipiReactionType.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => KipiReactionType(
        id: id,
        name: name,
      ),
      _ => throw const FormatException('Failed to parse KipiReactionType'),
    };
  }

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// Linked immunization record summary inside a KIPI report response.
class KipiImmunizationRecordSummary {
  const KipiImmunizationRecordSummary({
    required this.id,
    required this.vaccineNameSnapshot,
    required this.doseNumber,
  });

  factory KipiImmunizationRecordSummary.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'vaccineNameSnapshot': final String vaccineNameSnapshot,
        'doseNumber': final int doseNumber,
      } =>
        KipiImmunizationRecordSummary(
          id: id,
          vaccineNameSnapshot: vaccineNameSnapshot,
          doseNumber: doseNumber,
        ),
      _ => throw const FormatException(
        'Failed to parse KipiImmunizationRecordSummary',
      ),
    };
  }

  final String id;
  final String vaccineNameSnapshot;
  final int doseNumber;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vaccineNameSnapshot': vaccineNameSnapshot,
    'doseNumber': doseNumber,
  };
}

/// Adverse event following immunization (KIPI / AEFI) report (`V1KipiReportResponse`).
class KipiReport {
  const KipiReport({
    required this.id,
    required this.visitId,
    required this.immunizationRecordId,
    required this.reactionTypeId,
    required this.reactionTypeNameSnapshot,
    required this.createdAt,
    required this.updatedAt,
    required this.reactionType,
    required this.immunizationRecord,
    this.notes,
  });

  factory KipiReport.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'visitId': final String visitId,
        'immunizationRecordId': final String immunizationRecordId,
        'reactionTypeId': final String reactionTypeId,
        'reactionTypeNameSnapshot': final String reactionTypeNameSnapshot,
        'createdAt': final String createdAtStr,
        'updatedAt': final String updatedAtStr,
        'reactionType': final Map<String, dynamic> reactionTypeMap,
        'immunizationRecord': final Map<String, dynamic> immunizationRecordMap,
      } =>
        KipiReport(
          id: id,
          visitId: visitId,
          immunizationRecordId: immunizationRecordId,
          reactionTypeId: reactionTypeId,
          reactionTypeNameSnapshot: reactionTypeNameSnapshot,
          createdAt: DateTime.parse(createdAtStr),
          updatedAt: DateTime.parse(updatedAtStr),
          reactionType: KipiReactionType.fromJson(reactionTypeMap),
          immunizationRecord: KipiImmunizationRecordSummary.fromJson(
            immunizationRecordMap,
          ),
          notes: json['notes'] as String?,
        ),
      _ => throw const FormatException('Failed to parse KipiReport'),
    };
  }

  /// Unique identifier of the KIPI report.
  final String id;

  /// Identifier of the enclosing visit encounter.
  final String visitId;

  /// Identifier of the prior or concurrent immunization record this adverse reaction is linked to.
  final String immunizationRecordId;

  /// Identifier of the reaction category / symptom.
  final String reactionTypeId;

  /// Snapshot of reaction type name.
  final String reactionTypeNameSnapshot;

  /// Clinical notes or description of the adverse reaction.
  final String? notes;

  /// Timestamp when created.
  final DateTime createdAt;

  /// Timestamp when last modified.
  final DateTime updatedAt;

  /// Reaction type summary entity.
  final KipiReactionType reactionType;

  /// Linked immunization record summary entity.
  final KipiImmunizationRecordSummary immunizationRecord;

  Map<String, dynamic> toJson() => {
    'id': id,
    'visitId': visitId,
    'immunizationRecordId': immunizationRecordId,
    'reactionTypeId': reactionTypeId,
    'reactionTypeNameSnapshot': reactionTypeNameSnapshot,
    if (notes != null) 'notes': notes,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'reactionType': reactionType.toJson(),
    'immunizationRecord': immunizationRecord.toJson(),
  };
}
