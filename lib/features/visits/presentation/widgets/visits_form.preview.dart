import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/forui_wrapper.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/immunization_record.dart';
import '../../../../shared/models/immunization_status.dart';
import '../models/visit_form_data.dart';
import '../widgets/administered_doses_section.dart';
import '../widgets/facility_selector_section.dart';
import '../widgets/growth_measurement_section.dart';
import '../widgets/kipi_reporting_section.dart';
import '../widgets/recommended_doses_section.dart';
import '../widgets/visit_date_and_vitals_section.dart';

Widget _previewWrapper(Widget child) {
  return ForuiWrapper(
    child: FScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: child,
          ),
        ),
      ),
    ),
  );
}

final _sampleFacilities = [
  const Facility(
    id: 'fac_1',
    name: 'Posyandu Melati',
    type: FacilityType.posyandu,
    wilayahId: 'wil_1',
  ),
  const Facility(
    id: 'fac_2',
    name: 'Puskesmas Dolo',
    type: FacilityType.puskesmas,
    wilayahId: 'wil_2',
  ),
];

final _sampleVaccines = [
  const Vaccine(
    id: 'vac_bcg',
    name: 'BCG',
    doses: [
      VaccineDoseSchedule(
        id: 'sch_bcg_1',
        vaccineId: 'vac_bcg',
        doseNumber: 1,
        recommendedAgeMonths: 0,
      ),
    ],
  ),
  const Vaccine(
    id: 'vac_polio',
    name: 'Polio (bOPV)',
    doses: [
      VaccineDoseSchedule(
        id: 'sch_polio_1',
        vaccineId: 'vac_polio',
        doseNumber: 1,
        recommendedAgeMonths: 1,
      ),
      VaccineDoseSchedule(
        id: 'sch_polio_2',
        vaccineId: 'vac_polio',
        doseNumber: 2,
        recommendedAgeMonths: 2,
      ),
    ],
  ),
];

final _sampleReactionTypes = [
  const ReactionType(
    id: 'rt_fever',
    name: 'Demam Ringan',
    description: 'Suhu tubuh antara 37.5 - 38.5 C',
  ),
  const ReactionType(
    id: 'rt_swelling',
    name: 'Bengkak Lokal',
    description: 'Kemerahan atau bengkak pada lokasi suntikan',
  ),
];

final _samplePriorDoses = [
  ImmunizationRecord(
    id: 'ir_1',
    visitId: 'vis_prior_1',
    vaccineId: 'vac_bcg',
    doseNumber: 1,
    vaccineNameSnapshot: 'BCG',
    createdAt: DateTime(2024, 1, 15),
    updatedAt: DateTime(2024, 1, 15),
    vaccine: const ImmunizationVaccine(id: 'vac_bcg', name: 'BCG'),
  ),
];

@Preview(name: 'Facility Selector - Normal', group: 'Visits Form')
Widget facilitySelectorPreview() => _previewWrapper(
  FacilitySelectorSection(
    facilities: _sampleFacilities,
    selectedFacilityId: 'fac_1',
    hasNoFacilitiesAssigned: false,
    onFacilityChanged: (_) {},
  ),
);

@Preview(name: 'Facility Selector - 0 Facility Guard', group: 'Visits Form')
Widget facilitySelectorZeroGuardPreview() => _previewWrapper(
  FacilitySelectorSection(
    facilities: const [],
    selectedFacilityId: null,
    hasNoFacilitiesAssigned: true,
    onFacilityChanged: (_) {},
  ),
);

@Preview(name: 'Visit Date & Vitals Section', group: 'Visits Form')
Widget visitDateVitalsPreview() => _previewWrapper(
  VisitDateAndVitalsSection(
    visitDate: DateTime(2024, 10, 1),
    onDateSelected: (_) {},
    isDateEstimated: false,
    onDateEstimatedChanged: (_) {},
    temperatureController: TextEditingController(text: '36.8'),
  ),
);

@Preview(name: 'Recommended Doses Section - Loaded', group: 'Visits Form')
Widget recommendedDosesPreview() => _previewWrapper(
  RecommendedDosesSection(
    statusAsync: AsyncData(
      ImmunizationStatus(
        childId: 'ch_1',
        childOverallStatus: ChildOverallStatus.overdue,
        overdueDoses: [
          DoseStatusResult(
            vaccineId: 'vac_polio',
            vaccineName: 'Polio (bOPV)',
            doseNumber: 1,
            status: DoseStatus.overdue,
            recommendedAgeMonths: 1,
            dueDate: DateTime(2024, 2, 1),
          ),
        ],
        nextDueDoses: [
          DoseStatusResult(
            vaccineId: 'vac_bcg',
            vaccineName: 'BCG',
            doseNumber: 1,
            status: DoseStatus.notYetDue,
            recommendedAgeMonths: 0,
            dueDate: DateTime(2024, 10, 1),
          ),
        ],
      ),
    ),
    selectedDoses: const [(vaccineId: 'vac_bcg', doseNumber: 1)],
    onDoseToggled: (_) {},
  ),
);

@Preview(name: 'Administered Doses Section', group: 'Visits Form')
Widget administeredDosesPreview() => _previewWrapper(
  AdministeredDosesSection(
    doses: [
      AdministeredDoseRowData(
        id: 'row_1',
        vaccineId: 'vac_bcg',
        doseNumber: 1,
        lotBatch: 'BCG-2024-X',
      ),
    ],
    vaccines: _sampleVaccines,
    duplicateError: null,
    onAddDose: () {},
    onRemoveDose: (_) {},
    onVaccineChanged: (_, _) {},
    onDoseNumberChanged: (_, _) {},
  ),
);

@Preview(name: 'Growth Measurement - Enabled', group: 'Visits Form')
Widget growthMeasurementPreview() => _previewWrapper(
  GrowthMeasurementSection(
    enabled: true,
    onEnabledChanged: (_) {},
    weightController: TextEditingController(text: '6.2'),
    heightController: TextEditingController(text: '63.5'),
    headCircumferenceController: TextEditingController(text: '40.0'),
  ),
);

@Preview(name: 'KIPI Reporting - Prior Doses', group: 'Visits Form')
Widget kipiReportingPreview() => _previewWrapper(
  KipiReportingSection(
    enabled: true,
    onEnabledChanged: (_) {},
    priorImmunizationsAsync: AsyncData(_samplePriorDoses),
    reactionTypes: _sampleReactionTypes,
    kipiRows: [
      KipiReportRowData(
        id: 'kipi_1',
        immunizationRecordId: 'ir_1',
        reactionTypeId: 'rt_fever',
        notes: 'Demam ringan selama 1 hari',
      ),
    ],
    onAddKipiRow: () {},
    onRemoveKipiRow: (_) {},
    onPriorDoseChanged: (_, _) {},
    onReactionTypeChanged: (_, _) {},
  ),
);
