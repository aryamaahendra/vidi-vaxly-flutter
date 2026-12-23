import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_filter_sheet.dart';
import '../../../../shared/widgets/cascading_wilayah_picker.dart';
import '../providers/children_providers.dart';

/// Opens the Classic + Plush bottom sheet for Children roster filters
/// (`Sex`, `Facility`, `Wilayah`).
///
/// Updates [childrenFilterProvider] directly so existing dropdown & cascading
/// Wilayah interactions stay live while keeping the roster screen compact.
Future<void> showChildrenFilterSheet({
  required BuildContext context,
  required String wilayahScope,
}) {
  return showFSheet<void>(
    context: context,
    side: FLayout.btt,
    mainAxisMaxRatio: 0.85,
    useRootNavigator: true,
    builder: (context) => Container(
      key: const Key('children_advanced_filters_panel'),
      decoration: BoxDecoration(
        color: context.visualTokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.visualTokens.modalRadius),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: _ChildrenFilterSheetBody(wilayahScope: wilayahScope),
    ),
  );
}

class _ChildrenFilterSheetBody extends ConsumerWidget {
  const _ChildrenFilterSheetBody({required this.wilayahScope});

  final String wilayahScope;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final filter = ref.watch(childrenFilterProvider);
    final filterNotifier = ref.read(childrenFilterProvider.notifier);
    final facilitiesAsync = ref.watch(myFacilitiesProvider);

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
                child: _FacilityDropdown(
                  facilitiesAsync: facilitiesAsync,
                  selectedFacilityId: filter.facilityId,
                  onChanged: filterNotifier.setFacilityId,
                  onRetry: () => ref.invalidate(myFacilitiesProvider),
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
            keyPrefix: 'children_roster_wilayah_',
            onChanged: (w) => filterNotifier.setWilayahId(w?.id),
          ),
        ],
      ),
      footer: Row(
        spacing: 10,
        children: [
          Expanded(
            child: FButton(
              key: const Key('children_filter_sheet_reset'),
              variant: .outline,
              size: .lg,
              onPress: () {
                ref.read(wilayahCascadeFamily(wilayahScope).notifier).reset();
                filterNotifier.setSex(null);
                filterNotifier.setFacilityId(null);
                filterNotifier.setWilayahId(null);
              },
              child: Text(l10n.commonReset),
            ),
          ),
          Expanded(
            flex: 2,
            child: FButton(
              key: const Key('children_filter_sheet_apply'),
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
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final value = selectedSex?.toWire() ?? _allValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        FSelect<String>(
          key: ValueKey('children_filter_sex_${value}_${l10n.localeName}'),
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
          hint: l10n.scheduleStatusAll,
          items: {
            l10n.scheduleStatusAll: _allValue,
            ChildSex.male.localizedLabel(l10n): ChildSex.male.toWire(),
            ChildSex.female.localizedLabel(l10n): ChildSex.female.toWire(),
          },
        ),
      ],
    );
  }
}

class _FacilityDropdown extends StatelessWidget {
  const _FacilityDropdown({
    required this.facilitiesAsync,
    required this.selectedFacilityId,
    required this.onChanged,
    required this.onRetry,
  });

  final AsyncValue<List<Facility>> facilitiesAsync;
  final String? selectedFacilityId;
  final ValueChanged<String?> onChanged;
  final VoidCallback onRetry;

  static const _allValue = '__all__';

  Map<String, String> _buildItems(
    List<Facility> facilities,
    String allLabel,
    String Function(String id) fallbackLabel,
  ) {
    final nameCounts = <String, int>{};
    for (final f in facilities) {
      nameCounts[f.name] = (nameCounts[f.name] ?? 0) + 1;
    }

    final items = <String, String>{allLabel: _allValue};
    for (final f in facilities) {
      final isDuplicate = (nameCounts[f.name] ?? 0) > 1;
      final suffix = f.wilayah?.name ?? f.id;
      final label = isDuplicate ? '${f.name} ($suffix)' : f.name;
      // Guarantee unique map keys even if both name and suffix match.
      final uniqueLabel = items.containsKey(label) ? '$label [${f.id}]' : label;
      items[uniqueLabel] = f.id;
    }

    if (selectedFacilityId != null &&
        !items.values.contains(selectedFacilityId)) {
      items[fallbackLabel(selectedFacilityId!)] = selectedFacilityId!;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final facilities = facilitiesAsync.value ?? const [];
    final safeValue = selectedFacilityId ?? _allValue;
    final items = _buildItems(
      facilities,
      l10n.overdueFilterAllAssigned,
      l10n.childrenFacilitySelectedFallback,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
        FSelect<String>(
          key: ValueKey(
            'children_filter_facility_${safeValue}_${facilities.length}_${l10n.localeName}',
          ),
          control: FSelectControl.managed(
            initial: safeValue,
            onChange: (val) =>
                onChanged(val == null || val == _allValue ? null : val),
          ),
          hint: facilitiesAsync.isLoading
              ? l10n.wilayahLoadingOptions
              : l10n.overdueFilterAllAssigned,
          items: items,
        ),
        if (facilitiesAsync.hasError) ...[
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                l10n.childrenFacilityLoadError,
                style: typography.body.xs3.copyWith(color: tokens.crimson),
              ),
              FTappable(
                key: const Key('children_filter_facility_retry'),
                onPress: onRetry,
                child: Text(
                  l10n.commonRetry,
                  style: typography.body.xs3.copyWith(
                    color: tokens.tealDeep,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ] else if (facilitiesAsync.hasValue && facilities.isEmpty) ...[
          const SizedBox(height: 4),
          Text(
            l10n.childrenFacilityEmpty,
            style: typography.body.xs3.copyWith(color: tokens.inkMuted),
          ),
        ],
      ],
    );
  }
}
