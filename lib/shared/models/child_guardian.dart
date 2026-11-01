/// Relationship of guardian to registered child.
enum ChildRelationshipType {
  mother,
  father,
  guardian,
  grandmother,
  grandfather;

  static ChildRelationshipType fromString(String value) {
    return switch (value.trim().toUpperCase()) {
      'MOTHER' => ChildRelationshipType.mother,
      'FATHER' => ChildRelationshipType.father,
      'GUARDIAN' => ChildRelationshipType.guardian,
      'GRANDMOTHER' => ChildRelationshipType.grandmother,
      'GRANDFATHER' => ChildRelationshipType.grandfather,
      _ => throw FormatException('Unknown ChildRelationshipType: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      ChildRelationshipType.mother => 'MOTHER',
      ChildRelationshipType.father => 'FATHER',
      ChildRelationshipType.guardian => 'GUARDIAN',
      ChildRelationshipType.grandmother => 'GRANDMOTHER',
      ChildRelationshipType.grandfather => 'GRANDFATHER',
    };
  }
}

/// Sex of registered child.
enum ChildSex {
  male,
  female;

  static ChildSex fromString(String value) {
    return switch (value.trim().toUpperCase()) {
      'MALE' => ChildSex.male,
      'FEMALE' => ChildSex.female,
      _ => throw FormatException('Unknown ChildSex: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      ChildSex.male => 'MALE',
      ChildSex.female => 'FEMALE',
    };
  }
}

/// Blood type of registered child.
enum ChildBloodType {
  a,
  b,
  ab,
  o;

  static ChildBloodType fromString(String value) {
    return switch (value.trim().toUpperCase()) {
      'A' => ChildBloodType.a,
      'B' => ChildBloodType.b,
      'AB' => ChildBloodType.ab,
      'O' => ChildBloodType.o,
      _ => throw FormatException('Unknown ChildBloodType: $value'),
    };
  }

  String toWire() {
    return switch (this) {
      ChildBloodType.a => 'A',
      ChildBloodType.b => 'B',
      ChildBloodType.ab => 'AB',
      ChildBloodType.o => 'O',
    };
  }
}

/// Guardian details linked to a child.
class ChildGuardian {
  const ChildGuardian({
    required this.id,
    required this.name,
    required this.relationshipType,
    this.nik,
    this.phone,
    this.address,
  });

  factory ChildGuardian.fromJson(Map<String, dynamic> json) {
    return switch (json) {
      {
        'id': final String id,
        'name': final String name,
        'relationshipType': final String relationshipType,
      } =>
        ChildGuardian(
          id: id,
          name: name,
          relationshipType: ChildRelationshipType.fromString(relationshipType),
          nik: json['nik'] as String?,
          phone: json['phone'] as String?,
          address: json['address'] as String?,
        ),
      _ => throw const FormatException('Failed to parse ChildGuardian'),
    };
  }

  final String id;
  final String name;
  final ChildRelationshipType relationshipType;
  final String? nik;
  final String? phone;
  final String? address;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'relationshipType': relationshipType.toWire(),
    if (nik != null) 'nik': nik,
    if (phone != null) 'phone': phone,
    if (address != null) 'address': address,
  };
}
