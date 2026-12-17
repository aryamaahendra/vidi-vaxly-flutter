import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/core/errors/app_exception.dart';
import 'package:my_app/shared/models/wilayah.dart';
import 'package:my_app/shared/repositories/wilayah_repository.dart';
import 'package:my_app/shared/providers/reference_providers.dart';
import 'package:my_app/shared/widgets/cascading_wilayah_picker.dart';

import '../../helpers/fake_wilayah_repository.dart';
import '../../helpers/forui_test_wrapper.dart';

void main() {
  testWidgets(
    'CascadingWilayahPicker renders and cascades selections to leaf',
    (tester) async {
      final fakeWilayahRepo = FakeWilayahRepository();
      Wilayah? chosenDesa;

      await tester.pumpWidget(
        ForuiTestWrapper(
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: CascadingWilayahPicker(
                labelText: 'Wilayah Domicile',
                onChanged: (val) {
                  chosenDesa = val;
                },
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

  testWidgets(
    'CascadingWilayahPicker updates dropdown value dynamically when prefilled',
    (tester) async {
      final fakeWilayahRepo = FakeWilayahRepository();
      final container = ProviderContainer(
        overrides: [
          wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const ForuiTestWrapper(
            child: SingleChildScrollView(
              child: CascadingWilayahPicker(labelText: 'Wilayah Domicile'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger prefill
      await container
          .read(wilayahCascadeProvider.notifier)
          .prefillFromWilayah(FakeWilayahRepository.defaultDesa);
      await tester.pumpAndSettle();

      // Check dropdown displayed values
      expect(find.text('SULAWESI TENGAH'), findsOneWidget);
      expect(find.text('KABUPATEN SIGI'), findsOneWidget);
      expect(find.text('KECAMATAN DOLO'), findsOneWidget);
      expect(find.text('KABOBONA'), findsOneWidget);
    },
  );

  testWidgets(
    'CascadingWilayahPicker localizes tier labels and hints in id while preserving Wilayah names',
    (tester) async {
      final fakeWilayahRepo = FakeWilayahRepository();

      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(fakeWilayahRepo),
          ],
          child: const SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CascadingWilayahPicker(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Provinsi'), findsOneWidget);
      expect(find.text('Pilih provinsi'), findsOneWidget);
      expect(find.text('Kabupaten / Kota'), findsOneWidget);
      expect(find.text('Pilih kabupaten atau kota'), findsOneWidget);
      expect(find.text('Kecamatan'), findsOneWidget);
      expect(find.text('Pilih kecamatan'), findsOneWidget);
      expect(find.text('Desa / Kelurahan (Wajib)'), findsOneWidget);
      expect(find.text('Pilih desa atau kelurahan'), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('wilayah_picker_provinsi')));
      await tester.pumpAndSettle();
      expect(find.text('SULAWESI TENGAH'), findsOneWidget);
    },
  );

  testWidgets(
    'CascadingWilayahPicker localizes errors without leaking raw exception text',
    (tester) async {
      await tester.pumpWidget(
        ForuiTestWrapper(
          locale: const Locale('id'),
          overrides: [
            wilayahRepositoryProvider.overrideWithValue(
              FakeWilayahRepository(
                shouldFail: true,
                failureException: const AppException('RAW_WILAYAH_ERR'),
              ),
            ),
          ],
          child: const SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CascadingWilayahPicker(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('RAW_WILAYAH_ERR'), findsNothing);
      expect(
        find.text('Terjadi kesalahan. Silakan coba lagi.'),
        findsOneWidget,
      );
    },
  );
}
