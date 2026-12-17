import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../core/l10n/error_localizer.dart';
import '../../core/l10n/l10n_extensions.dart';
import '../l10n/enum_localizer.dart';
import '../models/wilayah.dart';
import '../providers/reference_providers.dart';

/// Interactive cascading 4-level Wilayah picker widget built on Forui [FSelect].
///
/// Presents dependent selects for `PROVINSI`, `KABUPATEN_KOTA`, `KECAMATAN`,
/// and `DESA_KELURAHAN`. Subordinate levels are disabled and cleared until their
/// parent level is selected. Leaf level selection emits [onChanged] with the
/// chosen `DESA_KELURAHAN` [Wilayah].
class CascadingWilayahPicker extends ConsumerWidget {
  const CascadingWilayahPicker({
    super.key,
    this.scope,
    this.provider,
    this.keyPrefix,
    this.onChanged,
    this.enabled = true,
    this.labelText,
  });

  /// Optional scope name when using [wilayahCascadeFamily].
  final String? scope;

  /// Optional provider to watch/read. Defaults to [wilayahCascadeFamily(scope)] or [wilayahCascadeProvider].
  final NotifierProvider<WilayahCascadeController, WilayahCascadeState>?
  provider;
  final String? keyPrefix;

  /// Callback invoked when a leaf [WilayahLevel.desaKelurahan] is selected or cleared.
  final ValueChanged<Wilayah?>? onChanged;

  /// Whether the picker is interactive.
  final bool enabled;

  /// Optional header label.
  final String? labelText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final effectiveProvider =
        provider ??
        (scope != null ? wilayahCascadeFamily(scope!) : wilayahCascadeProvider);
    final state = ref.watch(effectiveProvider);
    final controller = ref.read(effectiveProvider.notifier);
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final prefix = keyPrefix ?? 'wilayah_picker_';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: typography.body.sm.copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
        ],

        // 1. Provinsi Select
        _WilayahLevelSelect(
          key: Key('${prefix}provinsi'),
          label: WilayahLevel.provinsi.localizedLabel(l10n),
          hint: l10n.wilayahSelectProvince,
          value: state.selectedProvinsi,
          items: state.provinsiList,
          enabled: enabled,
          onChanged: (val) {
            controller.selectProvinsi(val);
            onChanged?.call(null);
          },
        ),
        const SizedBox(height: 12),

        // 2. Kabupaten / Kota Select
        _WilayahLevelSelect(
          key: Key('${prefix}kabupaten_kota'),
          label: WilayahLevel.kabupatenKota.localizedLabel(l10n),
          hint: l10n.wilayahSelectKabupatenKota,
          value: state.selectedKabupatenKota,
          items: state.kabupatenKotaList,
          enabled: enabled && state.selectedProvinsi != null,
          onChanged: (val) {
            controller.selectKabupatenKota(val);
            onChanged?.call(null);
          },
        ),
        const SizedBox(height: 12),

        // 3. Kecamatan Select
        _WilayahLevelSelect(
          key: Key('${prefix}kecamatan'),
          label: WilayahLevel.kecamatan.localizedLabel(l10n),
          hint: l10n.wilayahSelectKecamatan,
          value: state.selectedKecamatan,
          items: state.kecamatanList,
          enabled: enabled && state.selectedKabupatenKota != null,
          onChanged: (val) {
            controller.selectKecamatan(val);
            onChanged?.call(null);
          },
        ),
        const SizedBox(height: 12),

        // 4. Desa / Kelurahan Select (Leaf Level)
        _WilayahLevelSelect(
          key: Key('${prefix}desa_kelurahan'),
          label: l10n.wilayahVillageRequiredLabel,
          hint: l10n.wilayahSelectDesaKelurahan,
          description: l10n.wilayahSelectDesaKelurahan,
          value: state.selectedDesaKelurahan,
          items: state.desaKelurahanList,
          enabled: enabled && state.selectedKecamatan != null,
          onChanged: (val) {
            controller.selectDesaKelurahan(val);
            onChanged?.call(val);
          },
        ),

        if (state.error != null) ...[
          const SizedBox(height: 8),
          Text(
            localizeError(state.error!, l10n),
            style: typography.body.xs.copyWith(color: colors.destructive),
          ),
        ],
      ],
    );
  }
}

class _WilayahLevelSelect extends StatelessWidget {
  const _WilayahLevelSelect({
    required this.label,
    required this.hint,
    required this.value,
    required this.items,
    required this.enabled,
    required this.onChanged,
    this.description,
    super.key,
  });

  final String label;
  final String hint;
  final String? description;
  final Wilayah? value;
  final List<Wilayah> items;
  final bool enabled;
  final ValueChanged<Wilayah?> onChanged;

  @override
  Widget build(BuildContext context) {
    return FSelect<Wilayah>(
      label: Text(label),
      hint: hint,
      description: description != null ? Text(description!) : null,
      enabled: enabled,
      // Lifted control keeps UI in sync with Riverpod cascade/prefill state.
      control: FSelectControl.lifted(value: value, onChange: onChanged),
      items: {for (final item in items) item.name: item},
    );
  }
}
