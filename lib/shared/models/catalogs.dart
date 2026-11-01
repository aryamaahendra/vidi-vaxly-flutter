/// Common paginated response envelope for OpenAPI v1 endpoints.
class PaginatedList<T> {
  const PaginatedList({
    required this.items,
    required this.total,
    required this.page,
    required this.pageSize,
    required this.totalPages,
  });

  /// The list of items in the current page.
  final List<T> items;

  /// The total number of items across all pages.
  final int total;

  /// The 1-based page number.
  final int page;

  /// The number of items per page.
  final int pageSize;

  /// The total number of pages.
  final int totalPages;

  /// Whether there are more pages following this one.
  bool get hasNextPage => page < totalPages;

  /// Whether this is the first page.
  bool get isFirstPage => page <= 1;

  Map<String, dynamic> toJson(Object? Function(T value) toJsonT) => {
    'items': items.map(toJsonT).toList(),
    'total': total,
    'page': page,
    'pageSize': pageSize,
    'totalPages': totalPages,
  };
}

/// Recommended schedule rule for a single numbered dose of a [Vaccine].
class VaccineDoseSchedule {
  const VaccineDoseSchedule({
    required this.id,
    required this.vaccineId,
    required this.doseNumber,
    required this.recommendedAgeMonths,
    this.minIntervalDays,
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  factory VaccineDoseSchedule.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'vaccineId': final String vaccineId,
        'doseNumber': final num doseNumber,
        'recommendedAgeMonths': final num recommendedAgeMonths,
      } =>
        VaccineDoseSchedule(
          id: id,
          vaccineId: vaccineId,
          doseNumber: doseNumber.toInt(),
          recommendedAgeMonths: recommendedAgeMonths.toInt(),
          minIntervalDays: (json['minIntervalDays'] as num?)?.toInt(),
          active: json['active'] as bool? ?? true,
          createdAt: json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'] as String)
              : null,
          updatedAt: json['updatedAt'] != null
              ? DateTime.tryParse(json['updatedAt'] as String)
              : null,
        ),
      _ => throw const FormatException('Failed to parse VaccineDoseSchedule'),
    };
  }

  /// Unique identifier of the dose schedule entry.
  final String id;

  /// Identifier of the parent vaccine.
  final String vaccineId;

  /// The 1-based dose ordinal within the vaccine series.
  final int doseNumber;

  /// Recommended age in months when this dose should be administered.
  final int recommendedAgeMonths;

  /// Minimum spacing in days required since the previous dose, if any.
  final int? minIntervalDays;

  /// Whether this dose schedule rule is currently active.
  final bool active;

  /// Timestamp when created on the server.
  final DateTime? createdAt;

  /// Timestamp when last updated on the server.
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vaccineId': vaccineId,
    'doseNumber': doseNumber,
    'recommendedAgeMonths': recommendedAgeMonths,
    if (minIntervalDays != null) 'minIntervalDays': minIntervalDays,
    'active': active,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}

/// An immunization product containing one or more scheduled doses.
class Vaccine {
  const Vaccine({
    required this.id,
    required this.name,
    this.description,
    this.active = true,
    this.createdAt,
    this.updatedAt,
    this.doses = const [],
  });

  factory Vaccine.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => Vaccine(
        id: id,
        name: name,
        description: json['description'] as String?,
        active: json['active'] as bool? ?? true,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String)
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String)
            : null,
        doses:
            (json['doses'] as List<dynamic>?)
                ?.map(
                  (d) =>
                      VaccineDoseSchedule.fromJson(d as Map<String, dynamic>),
                )
                .toList() ??
            const [],
      ),
      _ => throw const FormatException('Failed to parse Vaccine'),
    };
  }

  /// Unique identifier of the vaccine product.
  final String id;

  /// Common clinical name of the vaccine (e.g., BCG, Polio (bOPV)).
  final String name;

  /// Optional clinical description or indications.
  final String? description;

  /// Whether this vaccine is currently active in the national schedule.
  final bool active;

  /// Timestamp when created on the server.
  final DateTime? createdAt;

  /// Timestamp when last updated on the server.
  final DateTime? updatedAt;

  /// Scheduled doses configured for this vaccine series.
  final List<VaccineDoseSchedule> doses;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    'active': active,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    'doses': doses.map((d) => d.toJson()).toList(),
  };

  /// Returns a copy of this vaccine with specified fields replaced.
  Vaccine copyWith({
    String? id,
    String? name,
    String? description,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<VaccineDoseSchedule>? doses,
  }) {
    return Vaccine(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      doses: doses ?? this.doses,
    );
  }
}

/// Standardized category of adverse post-immunization reaction (KIPI).
class ReactionType {
  const ReactionType({
    required this.id,
    required this.name,
    this.description,
    this.active = true,
    this.createdAt,
    this.updatedAt,
  });

  factory ReactionType.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {'id': final String id, 'name': final String name} => ReactionType(
        id: id,
        name: name,
        description: json['description'] as String?,
        active: json['active'] as bool? ?? true,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String)
            : null,
        updatedAt: json['updatedAt'] != null
            ? DateTime.tryParse(json['updatedAt'] as String)
            : null,
      ),
      _ => throw const FormatException('Failed to parse ReactionType'),
    };
  }

  /// Unique identifier of the reaction type.
  final String id;

  /// Descriptive clinical name of the reaction (e.g. Demam Ringan).
  final String name;

  /// Clinical notes or description of the reaction symptoms.
  final String? description;

  /// Whether this reaction category is active in selection lists.
  final bool active;

  /// Timestamp when created on the server.
  final DateTime? createdAt;

  /// Timestamp when last updated on the server.
  final DateTime? updatedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (description != null) 'description': description,
    'active': active,
    if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
  };
}

/// Session-cached reference metadata catalogs returned by `GET /api/v1/meta/catalogs`.
class Catalogs {
  const Catalogs({this.vaccines = const [], this.reactionTypes = const []});

  factory Catalogs.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'vaccines': final List<dynamic> rawVaccines,
        'reactionTypes': final List<dynamic> rawReactionTypes,
      } =>
        Catalogs(
          vaccines: rawVaccines
              .map((v) => Vaccine.fromJson(v as Map<String, dynamic>))
              .toList(),
          reactionTypes: rawReactionTypes
              .map((r) => ReactionType.fromJson(r as Map<String, dynamic>))
              .toList(),
        ),
      _ => throw const FormatException('Failed to parse Catalogs'),
    };
  }

  /// Active vaccines configured with dose schedules.
  final List<Vaccine> vaccines;

  /// Active post-immunization reaction types.
  final List<ReactionType> reactionTypes;

  Map<String, dynamic> toJson() => {
    'vaccines': vaccines.map((v) => v.toJson()).toList(),
    'reactionTypes': reactionTypes.map((r) => r.toJson()).toList(),
  };

  /// Returns a copy of [Catalogs] containing only active vaccines, active dose schedules,
  /// and active reaction types per reference caching specification.
  Catalogs activeOnly() {
    return Catalogs(
      vaccines: vaccines
          .where((v) => v.active)
          .map(
            (v) => v.copyWith(doses: v.doses.where((s) => s.active).toList()),
          )
          .toList(),
      reactionTypes: reactionTypes.where((r) => r.active).toList(),
    );
  }
}
