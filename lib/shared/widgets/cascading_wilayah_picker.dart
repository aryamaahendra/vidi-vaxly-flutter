// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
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
    this.onChanged,
    this.enabled = true,
    this.labelText,
  });

  /// Callback invoked when a leaf [WilayahLevel.desaKelurahan] is selected or cleared.
  final ValueChanged<Wilayah?>? onChanged;

  /// Whether the picker is interactive.
  final bool enabled;

  /// Optional header label.
  final String? labelText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(wilayahCascadeProvider);
    final controller = ref.read(wilayahCascadeProvider.notifier);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
          key: const Key('wilayah_picker_provinsi'),
          value: state.selectedProvinsi,
          decoration: const InputDecoration(
            labelText: 'Provinsi',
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
          key: const Key('wilayah_picker_kabupaten_kota'),
          value: state.selectedKabupatenKota,
          decoration: const InputDecoration(
            labelText: 'Kabupaten / Kota',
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
          key: const Key('wilayah_picker_kecamatan'),
          value: state.selectedKecamatan,
          decoration: const InputDecoration(
            labelText: 'Kecamatan',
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
          key: const Key('wilayah_picker_desa_kelurahan'),
          value: state.selectedDesaKelurahan,
          decoration: const InputDecoration(
            labelText: 'Desa / Kelurahan (Wajib)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.home_outlined),
            helperText: 'Pilih wilayah tingkat Desa/Kelurahan',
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
