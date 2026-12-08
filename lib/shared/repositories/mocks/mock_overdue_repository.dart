import '../../models/child_guardian.dart';
import '../../models/overdue.dart';
import '../overdue_repository.dart';

class MockOverdueRepository extends OverdueRepository {
  MockOverdueRepository() : super();

  final List<OverdueChild> _children = [
    OverdueChild(
      id: 'ov_mock_1',
      name: 'Muhammad Rizky',
      medicalRecordId: 'IMN-2024-00042',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 6, 15),
      sex: ChildSex.male,
      daysOverdue: 14,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_1',
          name: 'Siti Rahma',
          phone: '+6281234567890',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Polio 2',
          doseNumber: 2,
          dueDate: DateTime(2023, 8, 15),
          recommendedAgeMonths: 2,
          daysOverdue: 14,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_2',
      name: 'Aisyah Putri',
      medicalRecordId: 'IMN-2024-00043',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 9, 20),
      sex: ChildSex.female,
      daysOverdue: 45,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_2',
          name: 'Ahmad Fauzi',
          phone: '+6281298765432',
          relationship: 'FATHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'DPT-HB-Hib 1',
          doseNumber: 1,
          dueDate: DateTime(2023, 11, 20),
          recommendedAgeMonths: 2,
          daysOverdue: 45,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_3',
      name: 'Budi Santoso',
      medicalRecordId: 'IMN-2024-00044',
      facilityId: 'fac_posyandu_2',
      facilityName: 'Posyandu Melati',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 1, 10),
      sex: ChildSex.male,
      daysOverdue: 110,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_3',
          name: 'Dewi Lestari',
          phone: '+6281311112222',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Campak-Rubella (MR)',
          doseNumber: 1,
          dueDate: DateTime(2023, 10, 10),
          recommendedAgeMonths: 9,
          daysOverdue: 110,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_4',
      name: 'Citra Dewi',
      medicalRecordId: 'IMN-2024-00045',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_desa_dua',
      wilayahName: 'Desa Dua',
      dateOfBirth: DateTime(2023, 5, 5),
      sex: ChildSex.female,
      daysOverdue: 20,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_4',
          name: 'Hendra Gunawan',
          phone: '+6281344445555',
          relationship: 'FATHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'PCV 2',
          doseNumber: 2,
          dueDate: DateTime(2023, 8, 5),
          recommendedAgeMonths: 3,
          daysOverdue: 20,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_5',
      name: 'Dimas Pratama',
      medicalRecordId: 'IMN-2024-00046',
      facilityId: 'fac_puskesmas_1',
      facilityName: 'Puskesmas Dolo',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 8, 12),
      sex: ChildSex.male,
      daysOverdue: 65,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_5',
          name: 'Rina Kusuma',
          phone: '+6281555556666',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Polio 3',
          doseNumber: 3,
          dueDate: DateTime(2023, 11, 12),
          recommendedAgeMonths: 3,
          daysOverdue: 65,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_6',
      name: 'Eka Nur',
      medicalRecordId: 'IMN-2024-00047',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2022, 11, 1),
      sex: ChildSex.female,
      daysOverdue: 120,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_6',
          name: 'Joko Widodo',
          phone: '+6281777778888',
          relationship: 'FATHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'DPT-HB-Hib Lanjutan',
          doseNumber: 4,
          dueDate: DateTime(2024, 5, 1),
          recommendedAgeMonths: 18,
          daysOverdue: 120,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_7',
      name: 'Faisal Akbar',
      medicalRecordId: 'IMN-2024-00048',
      facilityId: 'fac_posyandu_2',
      facilityName: 'Posyandu Melati',
      wilayahId: 'wil_desa_dua',
      wilayahName: 'Desa Dua',
      dateOfBirth: DateTime(2023, 10, 1),
      sex: ChildSex.male,
      daysOverdue: 5,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_7',
          name: 'Nurul Hidayah',
          phone: '+6281999990000',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'BCG',
          doseNumber: 1,
          dueDate: DateTime(2023, 11, 1),
          recommendedAgeMonths: 1,
          daysOverdue: 5,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_8',
      name: 'Gita Safitri',
      medicalRecordId: 'IMN-2024-00049',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 4, 15),
      sex: ChildSex.female,
      daysOverdue: 75,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_8',
          name: 'Agus Setiawan',
          phone: '+6281212123434',
          relationship: 'FATHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'IPV',
          doseNumber: 1,
          dueDate: DateTime(2023, 8, 15),
          recommendedAgeMonths: 4,
          daysOverdue: 75,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_9',
      name: 'Hadi Prasetyo',
      medicalRecordId: 'IMN-2024-00050',
      facilityId: 'fac_puskesmas_1',
      facilityName: 'Puskesmas Dolo',
      wilayahId: 'wil_desa_dua',
      wilayahName: 'Desa Dua',
      dateOfBirth: DateTime(2023, 7, 22),
      sex: ChildSex.male,
      daysOverdue: 28,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_9',
          name: 'Endang Susilowati',
          phone: '+6281313135656',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Rotavirus 1',
          doseNumber: 1,
          dueDate: DateTime(2023, 9, 22),
          recommendedAgeMonths: 2,
          daysOverdue: 28,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_10',
      name: 'Intan Permata',
      medicalRecordId: 'IMN-2024-00051',
      facilityId: 'fac_posyandu_2',
      facilityName: 'Posyandu Melati',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 3, 3),
      sex: ChildSex.female,
      daysOverdue: 105,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_10',
          name: 'Bambang Irawan',
          phone: '+6281515157878',
          relationship: 'FATHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Campak-Rubella (MR)',
          doseNumber: 1,
          dueDate: DateTime(2023, 12, 3),
          recommendedAgeMonths: 9,
          daysOverdue: 105,
        ),
      ],
    ),
    OverdueChild(
      id: 'ov_mock_11',
      name: 'Kevin Sanjaya',
      medicalRecordId: 'IMN-2024-00052',
      facilityId: 'fac_posyandu_1',
      facilityName: 'Posyandu Mawar',
      wilayahId: 'wil_kabobona',
      wilayahName: 'Desa Kabobona',
      dateOfBirth: DateTime(2023, 11, 10),
      sex: ChildSex.male,
      daysOverdue: 18,
      guardians: const [
        OverdueGuardian(
          id: 'cg_mock_11',
          name: 'Maya Sari',
          phone: '+6281717179090',
          relationship: 'MOTHER',
        ),
      ],
      overdueDoses: [
        OverdueChildDose(
          vaccineName: 'Hepatitis B 0',
          doseNumber: 1,
          dueDate: DateTime(2023, 11, 11),
          recommendedAgeMonths: 0,
          daysOverdue: 18,
        ),
      ],
    ),
  ];

  @override
  Future<OverdueListResponse> getOverdue({
    int page = 1,
    int pageSize = 15,
    String? search,
    String? facilityId,
    String? wilayahId,
    String? vaccineName,
    OverdueRange? overdueRange,
    ChildSex? sex,
    DateTime? asOf,
  }) async {
    var filtered = List<OverdueChild>.from(_children);

    if (search != null && search.trim().isNotEmpty) {
      final query = search.trim().toLowerCase();
      filtered = filtered
          .where(
            (c) =>
                c.name.toLowerCase().contains(query) ||
                c.medicalRecordId.toLowerCase().contains(query),
          )
          .toList();
    }

    if (facilityId != null && facilityId.trim().isNotEmpty) {
      filtered = filtered.where((c) => c.facilityId == facilityId).toList();
    }

    if (wilayahId != null && wilayahId.trim().isNotEmpty) {
      filtered = filtered.where((c) => c.wilayahId == wilayahId).toList();
    }

    if (vaccineName != null && vaccineName.trim().isNotEmpty) {
      final vacQuery = vaccineName.trim().toLowerCase();
      filtered = filtered
          .where(
            (c) => c.overdueDoses.any(
              (d) => d.vaccineName.toLowerCase().contains(vacQuery),
            ),
          )
          .toList();
    }

    if (overdueRange != null) {
      filtered = filtered.where((c) {
        return switch (overdueRange) {
          OverdueRange.under1Month => c.daysOverdue < 30,
          OverdueRange.oneToThreeMonths =>
            c.daysOverdue >= 30 && c.daysOverdue <= 90,
          OverdueRange.overThreeMonths => c.daysOverdue > 90,
        };
      }).toList();
    }

    if (sex != null) {
      filtered = filtered.where((c) => c.sex == sex).toList();
    }

    final total = filtered.length;
    final totalPages = (total / pageSize).ceil().clamp(1, 99999);
    final startIndex = (page - 1) * pageSize;
    final pagedItems = startIndex < total
        ? filtered.skip(startIndex).take(pageSize).toList()
        : <OverdueChild>[];

    return OverdueListResponse(
      items: pagedItems,
      total: total,
      page: page,
      pageSize: pageSize,
      totalPages: totalPages,
      hasNextPage: page < totalPages,
      hasPreviousPage: page > 1,
    );
  }
}

/// Provides [OverdueRepository], switching to [MockOverdueRepository]
/// when [AppConfig.useMockAuth] is true.
