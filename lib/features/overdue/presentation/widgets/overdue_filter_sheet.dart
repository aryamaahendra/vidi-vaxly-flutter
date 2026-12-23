import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/catalogs.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_date_picker_field.dart';
import '../../../../shared/widgets/app_filter_sheet.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/overdue_providers.dart';

/// Opens the Classic + Plush bottom sheet for Overdue outreach filters
/// (`Sex`, `Vaccine`, `Facility`, `Evaluation Date`, `Wilayah`).
Future<void> showOverdueFilterSheet({
  required BuildContext context,
  required String wilayahScope,
}) {
  return showFSheet<void>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: 0.85,
    useRootNavigator: true,
    builder: (context) => Container(
      key: const Key('overdue_advanced_filters_panel'),
      decoration: BoxDecoration(
        color: context.visualTokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.visualTokens.modalRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _OverdueFilterSheetBody(wilayahScope: wilayahScope),
    ),
  );
}

class _OverdueFilterSheetBody extends ConsumerWidget {
  const _OverdueFilterSheetBody({required this.wilayahScope});

  final String wilayahScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(overdueFilterProvider);
    final filterNotifier = ref.read(overdueFilterProvider.notifier);
    final facilities = ref.watch(myFacilitiesProvider).value ?? const [];
    final vaccines =
        ref.watch(catalogsProvider).value?.vaccines ?? const <Vaccine>[];

    return AppFilterSheetScaffold(
      title: l10n.scheduleEligibleFilterButton,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _SexDropdown(
                  selectedSex: filter.sex,
                  onChanged: filterNotifier.setSex,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _VaccineDropdown(
                  vaccines: vaccines,
                  selectedVaccineName: filter.vaccineName,
                  onChanged: filterNotifier.setVaccineName,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _FacilityDropdown(
                  facilities: facilities,
                  selectedFacilityId: filter.facilityId,
                  onChanged: filterNotifier.setFacilityId,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _EvaluationDateField(
                  value: filter.asOf,
                  onChanged: filterNotifier.setAsOf,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            l10n.overdueFilterWilayah,
            style: typography.body.xs3.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 4),
          CascadingWilayahPicker(
            scope: wilayahScope,
            keyPrefix: 'overdue_wilayah_picker_',
            onChanged: (wilayah) => filterNotifier.setWilayahId(wilayah?.id),
          ),
        ],
      ),
      footer: Row(
        spacing: 10,
        children: [
          Expanded(
            child: FButton(
              key: const Key('overdue_filter_sheet_reset'),
              variant: .outline,
              size: .lg,
              onPress: () {
                ref.read(wilayahCascadeFamily(wilayahScope).notifier).reset();
                filterNotifier.setSex(null);
                filterNotifier.setVaccineName(null);
                filterNotifier.setFacilityId(null);
                filterNotifier.setAsOf(null);
                filterNotifier.setWilayahId(null);
              },
              child: Text(l10n.commonReset),
            ),
          ),
          Expanded(
            flex: 2,
            child: FButton(
              key: const Key('overdue_filter_sheet_apply'),
              variant: .primary,
              size: .lg,
              onPress: () => Navigator.of(context).pop(),
              child: Text(l10n.commonApply),
            ),
          ),
        ],
      ),
    );
  }
}

class _SexDropdown extends StatelessWidget {
  const _SexDropdown({required this.selectedSex, required this.onChanged});

  final ChildSex? selectedSex;
  final ValueChanged<ChildSex?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedSex?.toWire() ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.overdueFilterSex,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: const Key('overdue_filter_sex_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_sex_$value'),
            hint: l10n.scheduleStatusAll,
            control: FSelectControl.managed(
              initial: value,
              onChange: (val) {
                if (val == null || val == _allValue) {
                  onChanged(null);
                } else {
                  onChanged(ChildSex.fromString(val));
                }
              },
            ),
            items: {
              l10n.scheduleStatusAll: _allValue,
              ChildSex.male.localizedLabel(l10n): ChildSex.male.toWire(),
              ChildSex.female.localizedLabel(l10n): ChildSex.female.toWire(),
            },
          ),
        ),
      ],
    );
  }
}

class _VaccineDropdown extends StatelessWidget {
  const _VaccineDropdown({
    required this.vaccines,
    required this.selectedVaccineName,
    required this.onChanged,
  });

  final List<Vaccine> vaccines;
  final String? selectedVaccineName;
  final ValueChanged<String?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedVaccineName ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.overdueFilterVaccine,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: const Key('overdue_filter_vaccine_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_vaccine_$value'),
            hint: l10n.overdueFilterAllVaccines,
            control: FSelectControl.managed(
              initial: value,
              onChange: (val) =>
                  onChanged(val == null || val == _allValue ? null : val),
            ),
            items: {
              l10n.overdueFilterAllVaccines: _allValue,
              for (final v in vaccines) v.name: v.name,
            },
          ),
        ),
      ],
    );
  }
}

class _FacilityDropdown extends StatelessWidget {
  const _FacilityDropdown({
    required this.facilities,
    required this.selectedFacilityId,
    required this.onChanged,
  });

  final List<Facility> facilities;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;

  static const _allValue = '__all__';

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final value = selectedFacilityId ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          l10n.overdueFilterFacility,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        KeyedSubtree(
          key: const Key('overdue_filter_facility_dropdown'),
          child: FSelect<String>(
            key: ValueKey('overdue_filter_facility_$value'),
            hint: l10n.overdueFilterAllAssigned,
            control: FSelectControl.managed(
              initial: value,
              onChange: (val) =>
                  onChanged(val == null || val == _allValue ? null : val),
            ),
            items: {
              l10n.overdueFilterAllAssigned: _allValue,
              for (final f in facilities) f.name: f.id,
            },
          ),
        ),
      ],
    );
  }
}

class _EvaluationDateField extends StatelessWidget {
  const _EvaluationDateField({required this.value, required this.onChanged});

  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          context.l10n.overdueFilterEvaluationDate,
          style: typography.body.xs3.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        AppDatePickerField(
          key: const Key('overdue_filter_as_of_field'),
          value: value,
          clearable: true,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
