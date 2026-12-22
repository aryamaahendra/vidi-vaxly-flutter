import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/models/child_detail.dart';
import '../providers/children_providers.dart';
import '../providers/kms_image_provider.dart';
import 'kms_animal_selector.dart';
import 'kms_card_design.dart';

class KmsCard extends ConsumerStatefulWidget {
  const KmsCard({super.key, required this.child});

  final ChildDetail child;

  @override
  ConsumerState<KmsCard> createState() => _KmsCardState();
}

class _KmsCardState extends ConsumerState<KmsCard> {
  // The illustration is a local preference, never part of the child's record.
  KmsAnimal animal = KmsAnimal.tiger;

  final _cardKey = GlobalKey();
  final _animalPending = GlobalKey();
  final _qrPending = GlobalKey();
  bool _saving = false;

  Future<void> _download() async {
    if (_saving) return;
    setState(() => _saving = true);
    var saved = false;
    try {
      // The SVGs may still be decoding after the provider returns.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      if (_animalPending.currentContext != null ||
          _qrPending.currentContext != null ||
          ref.read(childQrCodeSvgProvider(widget.child.id)).asData == null) {
        throw StateError('Card is not ready');
      }
      final boundary =
          _cardKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final ByteData? bytes;
      try {
        bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (!mounted) return;
      saved = await ref.read(saveKmsImageProvider)(bytes!.buffer.asUint8List());
      if (!saved) return; // The user dismissed the save dialog.
    } catch (_) {
      saved = false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    showFToast(
      context: context,
      title: LocalizedText(
        (l10n) => saved ? l10n.kmsSaved : l10n.kmsSaveFailed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.visualTokens;
    final ready =
        ref.watch(childQrCodeSvgProvider(widget.child.id)).asData != null;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 448),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              l10n.kmsCardTitle,
              style: AppTheme.displayTextStyle(
                context,
                fontSize: context.theme.typography.body.lg.fontSize,
              ),
            ),
            RepaintBoundary(
              key: _cardKey,
              child: KmsCardDesign(
                child: widget.child,
                animal: animal,
                animalPending: _animalPending,
                qrPending: _qrPending,
              ),
            ),
            KmsAnimalSelector(
              selected: animal,
              onChanged: (value) => setState(() => animal = value),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FButton(
                    key: const Key('kms_download_button'),
                    style: .delta(
                      decoration: .delta([
                        .all(
                          .value(
                            BoxDecoration(
                              color: context.theme.colors.primary,
                              borderRadius: BorderRadius.circular(
                                tokens.buttonRadius,
                              ),
                              border: Border.all(
                                color: tokens.borderColor,
                                width: tokens.borderWidth,
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                    onPress: ready && !_saving ? _download : null,
                    prefix: const Icon(RemixIcons.download_2_line, size: 16),
                    child: Flexible(
                      child: Text(
                        _saving ? l10n.kmsSaving : l10n.kmsDownloadButton,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FButton(
                    key: const Key('kms_fullscreen_button'),
                    variant: .outline,
                    onPress: () =>
                        context.push('/children/${widget.child.id}/kms'),
                    prefix: const Icon(RemixIcons.fullscreen_line, size: 16),
                    child: Flexible(
                      child: Text(
                        l10n.kmsFullscreenButton,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
