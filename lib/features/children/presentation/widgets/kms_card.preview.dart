import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/forui_wrapper.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/child_list_item.dart';
import '../providers/children_providers.dart';
import 'kms_card.dart';

Widget _kmsCardWrapper(Widget child) {
  return ProviderScope(
    overrides: [
      childBarcodeSvgProvider.overrideWith(
        (ref, id) => '<svg width="200" height="50"><rect width="200" height="50" fill="black"/></svg>',
      ),
      childQrCodeSvgProvider.overrideWith(
        (ref, id) => '<svg width="100" height="100"><rect width="100" height="100" fill="black"/></svg>',
      ),
    ],
    child: ForuiWrapper(
      child: FScaffold(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

final _previewChild = ChildDetail(
  id: 'ch_preview_1',
  name: 'Muhammad Rizky Pratama',
  nik: '3201010101230001',
  dateOfBirth: DateTime(2023, 6, 15),
  sex: ChildSex.male,
  bloodType: ChildBloodType.o,
  medicalRecordId: 'IMN-2024-00042',
  active: true,
  wilayah: const ChildWilayahSummary(
    id: 'wil_kabobona',
    name: 'Kabobona',
    code: '72.01.01.2001',
    level: 'DESA_KELURAHAN',
  ),
  placeOfBirth: 'Bogor',
  guardians: const [
    ChildGuardian(
      id: 'cg_preview_1',
      name: 'Siti Rahma',
      relationshipType: ChildRelationshipType.mother,
      nik: '3201015505900001',
      phone: '+6281234567890',
      address: 'Jl. Melati No. 12',
    ),
  ],
);

@Preview(name: 'KMS Card Standard', group: 'Children KMS')
Widget kmsCardPreview() => _kmsCardWrapper(KmsCard(child: _previewChild));

@Preview(name: 'KMS Card Without Fullscreen', group: 'Children KMS')
Widget kmsCardNoFullscreenPreview() =>
    _kmsCardWrapper(KmsCard(child: _previewChild, allowFullscreen: false));
