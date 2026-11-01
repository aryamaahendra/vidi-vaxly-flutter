import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';
import 'package:my_app/shared/widgets/cascading_wilayah_picker.dart';

import '../../helpers/fake_wilayah_repository.dart';

void main() {
  testWidgets(
    'CascadingWilayahPicker renders and cascades selections to leaf',
    (tester) async {
      final fakeWilayahRepo = FakeWilayahRepository();
      Wilayah? chosenDesa;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: CascadingWilayahPicker(
                  labelText: 'Wilayah Domicile',
                  onChanged: (val) {
                    chosenDesa = val;
                  },
                ),
              ),
            ),
          ),
        ),
      );

      // Initial load: microtask loads Provinsi list
      await tester.pumpAndSettle();

      expect(find.text('Wilayah Domicile'), findsOneWidget);
      expect(find.byKey(const Key('wilayah_picker_provinsi')), findsOneWidget);
      expect(
        find.byKey(const Key('wilayah_picker_kabupaten_kota')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('wilayah_picker_kecamatan')), findsOneWidget);
      expect(
        find.byKey(const Key('wilayah_picker_desa_kelurahan')),
        findsOneWidget,
      );

      // Select Provinsi
      await tester.tap(find.byKey(const Key('wilayah_picker_provinsi')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SULAWESI TENGAH').last);
      await tester.pumpAndSettle();

      // Select Kabupaten
      await tester.tap(find.byKey(const Key('wilayah_picker_kabupaten_kota')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('KABUPATEN SIGI').last);
      await tester.pumpAndSettle();

      // Select Kecamatan
      await tester.tap(find.byKey(const Key('wilayah_picker_kecamatan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('KECAMATAN DOLO').last);
      await tester.pumpAndSettle();

      // Select Desa (leaf level)
      await tester.tap(find.byKey(const Key('wilayah_picker_desa_kelurahan')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('KABOBONA').last);
      await tester.pumpAndSettle();

      expect(chosenDesa?.name, 'KABOBONA');
      expect(chosenDesa?.level, WilayahLevel.desaKelurahan);
    },
  );
}
