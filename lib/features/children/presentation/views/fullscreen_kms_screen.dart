import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';

/// High-contrast, distraction-free view for physical scanning at health posts/clinics.
/// Route: `/children/:id/kms`
class FullscreenKmsScreen extends ConsumerWidget {
  const FullscreenKmsScreen({super.key, required this.childId});

  final String childId;

  Future<void> _copyMrid(BuildContext context, String medicalRecordId) async {
    try {
      await Clipboard.setData(ClipboardData(text: medicalRecordId));
      if (!context.mounted) return;
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.kmsCopiedMrid),
        duration: const Duration(seconds: 2),
      );
    } catch (_) {
      if (!context.mounted) return;
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.kmsCopyFailed),
        icon: const Icon(RemixIcons.error_warning_line, size: 16),
        duration: const Duration(seconds: 3),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childDetailAsync = ref.watch(childDetailProvider(childId));
    final barcodeAsync = ref.watch(childBarcodeSvgProvider(childId));
    final qrCodeAsync = ref.watch(childQrCodeSvgProvider(childId));

    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return FScaffold(
      childPad: false,
      header: FHeader.nested(
        prefixes: [
          FHeaderAction.back(
            key: const Key('fullscreen_kms_back_button'),
            onPress: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/children/$childId');
              }
            },
          ),
        ],
        title: Text(l10n.kmsScannerTitle),
      ),
      child: SafeArea(
        child: childDetailAsync.when(
          data: (child) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                child: ContentConstraint(
                  maxWidth: 600,
                  padding: EdgeInsets.zero,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Child Name & Demographics Summary
                      Text(
                        child.name,
                        key: const Key('fullscreen_child_name'),
                        textAlign: TextAlign.center,
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.display.sm.fontSize,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Medical Record ID Pill with labeled 48px tap-to-copy
                      Center(
                        child: Semantics(
                          button: true,
                          label: l10n.kmsCopyMridSemantics(
                            child.medicalRecordId,
                          ),
                          child: FTappable(
                            key: const Key('fullscreen_copy_mrid'),
                            onPress: () =>
                                _copyMrid(context, child.medicalRecordId),
                            builder: (_, _, childWidget) => childWidget!,
                            child: Container(
                              constraints: const BoxConstraints(
                                minWidth: 48,
                                minHeight: 48,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.paperAlt,
                                borderRadius: BorderRadius.circular(
                                  tokens.badgeRadius,
                                ),
                                border: Border.all(
                                  color: tokens.borderColor,
                                  width: tokens.borderWidth,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      child.medicalRecordId,
                                      key: const Key('fullscreen_child_mrid'),
                                      textAlign: TextAlign.center,
                                      style: AppTheme.monoTextStyle(
                                        context,
                                        fontSize: typography.body.md.fontSize,
                                        fontWeight: FontWeight.w700,
                                        color: tokens.ink,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ExcludeSemantics(
                                    child: Icon(
                                      RemixIcons.file_copy_line,
                                      size: 16,
                                      color: tokens.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      Text(
                        l10n.kmsScannerDobMeta(
                          formatUtcDate(child.dateOfBirth, l10n: l10n),
                          formatChildAge(child.dateOfBirth, l10n: l10n),
                          child.wilayah.name,
                        ),
                        textAlign: TextAlign.center,
                        style: typography.body.sm.copyWith(
                          color: tokens.inkMuted,
                          height: 1.45,
                        ),
                      ),

                      const SizedBox(height: 24),

                      // QR Code Card
                      _KmsCodeCard(
                        header: l10n.kmsQrCodeHeader,
                        svgAsync: qrCodeAsync,
                        svgKey: const Key('fullscreen_qr_svg'),
                        errorTitle: l10n.kmsQrLoadError,
                        retryKey: const Key('fullscreen_qr_retry_button'),
                        onRetry: () =>
                            ref.invalidate(childQrCodeSvgProvider(childId)),
                        canvasSize: const Size(220, 220),
                      ),

                      const SizedBox(height: 20),

                      // Barcode Card
                      _KmsCodeCard(
                        header: l10n.kmsBarcodeHeader,
                        svgAsync: barcodeAsync,
                        svgKey: const Key('fullscreen_barcode_svg'),
                        errorTitle: l10n.kmsBarcodeLoadError,
                        retryKey: const Key('fullscreen_barcode_retry_button'),
                        onRetry: () =>
                            ref.invalidate(childBarcodeSvgProvider(childId)),
                        canvasHeight: 96,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => const Center(child: FCircularProgress()),
          error: (err, _) => Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ContentConstraint(
                maxWidth: 480,
                padding: EdgeInsets.zero,
                child: AppSurfaceCard(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        RemixIcons.error_warning_line,
                        size: 22,
                        color: tokens.crimson,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.kmsLoadError,
                        textAlign: TextAlign.center,
                        style: AppTheme.displayTextStyle(
                          context,
                          fontSize: typography.body.lg.fontSize,
                          color: tokens.crimson,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        localizeError(err, l10n),
                        textAlign: TextAlign.center,
                        style: typography.body.sm.copyWith(
                          color: tokens.inkMuted,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: FButton(
                          onPress: () {
                            ref.invalidate(childDetailProvider(childId));
                            ref.invalidate(childBarcodeSvgProvider(childId));
                            ref.invalidate(childQrCodeSvgProvider(childId));
                          },
                          prefix: const Icon(RemixIcons.refresh_line, size: 16),
                          child: Text(l10n.commonRetry),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KmsCodeCard extends StatelessWidget {
  const _KmsCodeCard({
    required this.header,
    required this.svgAsync,
    required this.svgKey,
    required this.errorTitle,
    required this.retryKey,
    required this.onRetry,
    this.canvasSize,
    this.canvasHeight,
  });

  final String header;
  final AsyncValue<String> svgAsync;
  final Key svgKey;
  final String errorTitle;
  final Key retryKey;
  final VoidCallback onRetry;
  final Size? canvasSize;
  final double? canvasHeight;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            header,
            textAlign: TextAlign.center,
            style: typography.body.xs.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: tokens.inkMuted,
            ),
          ),
          const SizedBox(height: 12),
          svgAsync.when(
            data: (svg) => Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                // Why: high-contrast white scan field required for optical QR/barcode scanners.
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(tokens.innerRadius),
                border: Border.all(color: tokens.borderColor, width: 1),
              ),
              child: SizedBox(
                width: canvasSize?.width,
                height: canvasSize?.height ?? canvasHeight,
                child: SvgPicture.string(svg, key: svgKey, fit: BoxFit.contain),
              ),
            ),
            loading: () => SizedBox(
              width: canvasSize?.width,
              height: canvasSize?.height ?? canvasHeight,
              child: const Center(child: FCircularProgress()),
            ),
            error: (err, _) => Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: tokens.coralSoft,
                  borderRadius: BorderRadius.circular(tokens.innerRadius),
                  border: Border.all(
                    color: tokens.borderColor,
                    width: tokens.borderWidth,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      RemixIcons.error_warning_line,
                      size: 20,
                      color: tokens.crimson,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      errorTitle,
                      textAlign: TextAlign.center,
                      style: typography.body.sm.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.crimson,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localizeError(err, l10n),
                      textAlign: TextAlign.center,
                      style: typography.body.xs.copyWith(
                        color: tokens.ink,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.kmsCodeFallbackHint,
                      textAlign: TextAlign.center,
                      style: typography.body.xs2.copyWith(
                        color: tokens.inkMuted,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FButton(
                        key: retryKey,
                        variant: .outline,
                        onPress: onRetry,
                        prefix: const Icon(RemixIcons.refresh_line, size: 16),
                        child: Text(l10n.commonRetry),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
