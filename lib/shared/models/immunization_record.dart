/// Vaccine summary attached to an [ImmunizationRecord].
class ImmunizationVaccine {
  const ImmunizationVaccine({required this.id, required this.name});

  factory ImmunizationVaccine.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => ImmunizationVaccine(
        id: id,
        name: name,
      ),
      _ => throw const FormatException('Failed to parse ImmunizationVaccine'),
    };
  }

  final String id;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// An administered vaccine dose record within a visit encounter (`V1ImmunizationRecordResponse`).
class ImmunizationRecord {
  const ImmunizationRecord({
    required this.id,
    required this.visitId,
    required this.vaccineId,
    required this.doseNumber,
    required this.vaccineNameSnapshot,
    required this.createdAt,
    required this.updatedAt,
    required this.vaccine,
    this.vaccineDoseScheduleId,
    this.lotBatch,
  });

  factory ImmunizationRecord.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'visitId': final String visitId,
        'vaccineId': final String vaccineId,
        'doseNumber': final int doseNumber,
        'vaccineNameSnapshot': final String vaccineNameSnapshot,
        'createdAt': final String createdAtStr,
        'updatedAt': final String updatedAtStr,
        'vaccine': final Map<String, dynamic> vaccineMap,
      } =>
        ImmunizationRecord(
          id: id,
          visitId: visitId,
          vaccineId: vaccineId,
          doseNumber: doseNumber,
          vaccineNameSnapshot: vaccineNameSnapshot,
          createdAt: DateTime.parse(createdAtStr),
          updatedAt: DateTime.parse(updatedAtStr),
          vaccine: ImmunizationVaccine.fromJson(vaccineMap),
          vaccineDoseScheduleId: json['vaccineDoseScheduleId'] as String?,
          lotBatch: json['lotBatch'] as String?,
        ),
      _ => throw const FormatException('Failed to parse ImmunizationRecord'),
    };
  }

  /// Unique identifier of the immunization record.
  final String id;

  /// Identifier of the enclosing visit encounter.
  final String visitId;

  /// Identifier of the vaccine administered.
  final String vaccineId;

  /// Optional specific vaccine dose schedule identifier.
  final String? vaccineDoseScheduleId;

  /// Ordinal dose number in series (e.g. 1, 2, 3).
  final int doseNumber;

  /// Vaccine manufacturing lot/batch number.
  final String? lotBatch;

  /// Historical snapshot of vaccine name at time of administration.
  final String vaccineNameSnapshot;

  /// Timestamp when created.
  final DateTime createdAt;

  /// Timestamp when last modified.
  final DateTime updatedAt;

  /// Vaccine summary entity.
  final ImmunizationVaccine vaccine;

  Map<String, dynamic> toJson() => {
    'id': id,
    'visitId': visitId,
    'vaccineId': vaccineId,
    if (vaccineDoseScheduleId != null)
      'vaccineDoseScheduleId': vaccineDoseScheduleId,
    'doseNumber': doseNumber,
    if (lotBatch != null) 'lotBatch': lotBatch,
    'vaccineNameSnapshot': vaccineNameSnapshot,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'vaccine': vaccine.toJson(),
  };
}
