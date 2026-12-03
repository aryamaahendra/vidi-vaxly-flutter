import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/wilayah.dart';
import '../providers/reference_providers.dart';

/// Interactive cascading 4-level Wilayah picker widget.
///
/// Presents dropdowns for `PROVINSI`, `KABUPATEN_KOTA`, `KECAMATAN`, and `DESA_KELURAHAN`.
/// Subordinate levels are disabled and cleared until their parent level is selected.
/// Leaf level selection emits [onChanged] with the chosen `DESA_KELURAHAN` [Wilayah].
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
    final effectiveProvider =
        provider ??
        (scope != null ? wilayahCascadeFamily(scope!) : wilayahCascadeProvider);
    final state = ref.watch(effectiveProvider);
    final controller = ref.read(effectiveProvider.notifier);
    final theme = Theme.of(context);
    final prefix = keyPrefix ?? 'wilayah_picker_';
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (labelText != null) ...[
          Text(
            labelText!,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
        ],

        // 1. Provinsi Dropdown
        DropdownButtonFormField<Wilayah>(
          key: Key('${prefix}provinsi'),
          initialValue: state.selectedProvinsi,
          decoration: const InputDecoration(
            labelText: 'Province',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.map_outlined),
          ),
          items: state.provinsiList.map((prov) {
            return DropdownMenuItem<Wilayah>(
              key: Key('provinsi_${prov.id}'),
              value: prov,
              child: Text(prov.name),
            );
          }).toList(),
          onChanged: enabled
              ? (val) {
                  controller.selectProvinsi(val);
                  onChanged?.call(null);
                }
              : null,
        ),
        const SizedBox(height: 12),

        // 2. Kabupaten / Kota Dropdown
        DropdownButtonFormField<Wilayah>(
          key: Key('${prefix}kabupaten_kota'),
          initialValue: state.selectedKabupatenKota,
          decoration: const InputDecoration(
            labelText: 'Regency / City',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.location_city_outlined),
          ),
          items: state.kabupatenKotaList.map((kab) {
            return DropdownMenuItem<Wilayah>(
              key: Key('kab_${kab.id}'),
              value: kab,
              child: Text(kab.name),
            );
          }).toList(),
          onChanged: enabled && state.selectedProvinsi != null
              ? (val) {
                  controller.selectKabupatenKota(val);
                  onChanged?.call(null);
                }
              : null,
        ),
        const SizedBox(height: 12),

        // 3. Kecamatan Dropdown
        DropdownButtonFormField<Wilayah>(
          key: Key('${prefix}kecamatan'),
          initialValue: state.selectedKecamatan,
          decoration: const InputDecoration(
            labelText: 'District',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.holiday_village_outlined),
          ),
          items: state.kecamatanList.map((kec) {
            return DropdownMenuItem<Wilayah>(
              key: Key('kec_${kec.id}'),
              value: kec,
              child: Text(kec.name),
            );
          }).toList(),
          onChanged: enabled && state.selectedKabupatenKota != null
              ? (val) {
                  controller.selectKecamatan(val);
                  onChanged?.call(null);
                }
              : null,
        ),
        const SizedBox(height: 12),

        // 4. Desa / Kelurahan Dropdown (Leaf Level)
        DropdownButtonFormField<Wilayah>(
          key: Key('${prefix}desa_kelurahan'),
          initialValue: state.selectedDesaKelurahan,
          decoration: const InputDecoration(
            labelText: 'Village / Ward (Required)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.home_outlined),
            helperText: 'Select a village or ward',
          ),
          items: state.desaKelurahanList.map((desa) {
            return DropdownMenuItem<Wilayah>(
              key: Key('desa_${desa.id}'),
              value: desa,
              child: Text(desa.name),
            );
          }).toList(),
          onChanged: enabled && state.selectedKecamatan != null
              ? (val) {
                  controller.selectDesaKelurahan(val);
                  onChanged?.call(val);
                }
              : null,
        ),

        if (state.errorMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            state.errorMessage!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}
