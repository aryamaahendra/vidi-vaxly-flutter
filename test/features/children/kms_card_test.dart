import 'dart:async';
import 'dart:typed_data';

import 'package:aldol/app/theme.dart';
import 'package:aldol/features/children/presentation/providers/children_providers.dart';
import 'package:aldol/features/children/presentation/providers/kms_image_provider.dart';
import 'package:aldol/features/children/presentation/widgets/kms_card_design.dart';
import 'package:aldol/features/children/presentation/widgets/kms_animal_selector.dart';
import 'package:aldol/features/children/presentation/widgets/kms_card.dart';
import 'package:aldol/shared/models/child_detail.dart';
import 'package:aldol/shared/models/child_guardian.dart';
import 'package:aldol/shared/models/child_list_item.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../helpers/forui_test_wrapper.dart';

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);
  const svg =
      '<svg width="100" height="100"><rect width="50" height="50"/></svg>';
  final child = ChildDetail(
    id: 'child',
    name: 'Muhammad Rizky Pratama Aditya Ramadhan',
    dateOfBirth: DateTime.utc(2023, 6, 15),
    sex: ChildSex.male,
    medicalRecordId: 'IMN-2024-00042',
    active: true,
    wilayah: const ChildWilayahSummary(id: 'desa', name: 'Kabobona'),
  );

  Widget subject({
    bool indonesian = false,
    SaveKmsImage? save,
    FutureOr<String> Function()? load,
  }) => ForuiTestWrapper(
    locale: Locale(indonesian ? 'id' : 'en'),
    colorTheme: indonesian ? ColorThemeId.obsidian : ColorThemeId.sage,
    overrides: [
      if (save != null) saveKmsImageProvider.overrideWithValue(save),
      childQrCodeSvgProvider.overrideWith(
        (ref, id) => load == null ? svg : load(),
      ),
    ],
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: KmsCard(child: child),
    ),
  );

  for (final width in [400, 700, 1000, 1400]) {
    testWidgets(
      'KMS at $width px supports all illustrations and missing fields',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width.toDouble(), 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final id = width == 400 || width == 1000;
        if (width == 400) {
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        }
        await tester.pumpWidget(subject(indonesian: id));
        await tester.pumpAndSettle();
        final button = find.byKey(const Key('kms_download_button'));
        final card = find.byType(KmsCardDesign);
        expect(tester.getSize(button).width, tester.getSize(card).width);
        expect(tester.widget<FButton>(button).variant, FButtonVariant.primary);
        expect(find.text(child.name), findsOneWidget);
        expect(find.text('15 Jun 2023'), findsOneWidget);
        expect(find.text(id ? 'Tempat Lahir' : 'Place of Birth'), findsNothing);
        expect(find.text('—'), findsOneWidget);
        expect(find.byKey(const ValueKey(KmsAnimal.tiger)), findsOneWidget);
        final labels = id
            ? ['Harimau', 'Gajah', 'Panda', 'Singa']
            : ['Tiger', 'Elephant', 'Panda', 'Lion'];
        for (final option in KmsAnimal.values.reversed) {
          final target = find.text(labels[option.index]);
          await tester.ensureVisible(target);
          await tester.tap(target);
          await tester.pumpAndSettle();
          expect(find.byKey(ValueKey(option)), findsOneWidget);
          expect(find.byKey(const Key('kms_qr_svg')), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('downloads only the selected card as a PNG', (tester) async {
    Uint8List? result;
    await tester.pumpWidget(
      subject(
        save: (bytes) async {
          result = bytes;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(800, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panda'));
    await tester.pumpAndSettle();
    final design = find.byType(KmsCardDesign);
    expect(tester.widget<KmsCardDesign>(design).animal, KmsAnimal.panda);
    final size = tester.getSize(design);
    await tester.ensureVisible(find.text('Download PNG'));
    await tester.tap(find.text('Download PNG'));
    await tester.pump();
    // Rasterization happens on the engine thread outside the fake test clock.
    for (var i = 0; i < 100 && result == null; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump();
    }
    expect(result, isNotNull);
    final bytes = result!;
    expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
    final header = ByteData.sublistView(bytes);
    expect(header.getUint32(16), closeTo(size.width * 3, 1));
    expect(header.getUint32(20), closeTo(size.height * 3, 1));
    await tester.pumpAndSettle();
    expect(find.text('KMS image saved'), findsOneWidget);
  });

  testWidgets('QR failure can be retried without losing the selection', (
    tester,
  ) async {
    final pending = Completer<String>();
    var attempts = 0;
    var saves = 0;
    await tester.pumpWidget(
      subject(
        load: () => ++attempts == 1 ? pending.future : svg,
        save: (_) async {
          saves++;
          return true;
        },
      ),
    );
    await tester.pump();
    expect(find.byType(FCircularProgress), findsOneWidget);
    pending.completeError(StateError('private failure'));
    await tester.pumpAndSettle();
    expect(find.text('QR code unavailable'), findsOneWidget);
    await tester.ensureVisible(find.text('Download PNG'));
    await tester.tap(find.text('Download PNG'));
    await tester.pumpAndSettle();
    expect(saves, 0);
    expect(
      find.text('Could not save the KMS image. Please try again.'),
      findsNothing,
    );
    await tester.ensureVisible(find.text('Lion'));
    await tester.tap(find.text('Lion'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Retry'));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(attempts, 2);
    expect(find.byKey(const ValueKey(KmsAnimal.lion)), findsOneWidget);
    expect(find.byKey(const Key('kms_qr_svg')), findsOneWidget);
  });
}
