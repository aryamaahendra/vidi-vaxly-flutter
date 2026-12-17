import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';

/// High-contrast, distraction-free view for physical scanning at health posts/clinics.
/// Route: `/children/:id/kms`
class FullscreenKmsScreen extends ConsumerWidget {
  const FullscreenKmsScreen({super.key, required this.childId});

  final String childId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childDetailAsync = ref.watch(childDetailProvider(childId));
    final barcodeAsync = ref.watch(childBarcodeSvgProvider(childId));
    final qrCodeAsync = ref.watch(childQrCodeSvgProvider(childId));

    final colors = context.theme.colors;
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
                child: ContentConstraint(
                  maxWidth: 600,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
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
                          fontSize: 26,
                          color: colors.foreground,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Medical Record ID Pill with tap-to-copy
                      Center(
                        child: GestureDetector(
                          key: const Key('fullscreen_copy_mrid'),
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: child.medicalRecordId),
                            );
                            showFToast(
                              context: context,
                              title: LocalizedText(
                                (l10n) => l10n.kmsCopiedMrid,
                              ),
                              duration: const Duration(seconds: 2),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: colors.muted,
                              border: Border.all(color: colors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                context.theme.icons.chevronRight(context),
                                const SizedBox(width: 8),
                                Text(
                                  child.medicalRecordId,
                                  key: const Key('fullscreen_child_mrid'),
                                  style: AppTheme.monoTextStyle(
                                    context,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: colors.foreground,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                context.theme.icons.check(context),
                              ],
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
                        style: TextStyle(
                          color: colors.mutedForeground,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 32),

                      // High Contrast QR Code
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: // Why: high-contrast white/black required for reliable QR/barcode scanning.
                          const Color(
                            0xFFFFFFFF,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF000000).withAlpha(15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              l10n.kmsQrCodeHeader,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: colors.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: 220,
                              height: 220,
                              child: qrCodeAsync.when(
                                data: (svg) => SvgPicture.string(
                                  svg,
                                  key: const Key('fullscreen_qr_svg'),
                                  fit: BoxFit.contain,
                                ),
                                loading: () =>
                                    const Center(child: FCircularProgress()),
                                error: (_, _) => Center(
                                  child: context.theme.icons.circleAlert(
                                    context,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // High Contrast Barcode
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: // Why: high-contrast white/black required for reliable QR/barcode scanning.
                          const Color(
                            0xFFFFFFFF,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: colors.border, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF000000).withAlpha(15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Text(
                              l10n.kmsBarcodeHeader,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: colors.mutedForeground,
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              height: 90,
                              child: barcodeAsync.when(
                                data: (svg) => SvgPicture.string(
                                  svg,
                                  key: const Key('fullscreen_barcode_svg'),
                                  fit: BoxFit.contain,
                                ),
                                loading: () =>
                                    const Center(child: FCircularProgress()),
                                error: (_, _) => Center(
                                  child: context.theme.icons.circleAlert(
                                    context,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            );
          },
          loading: () => const Center(child: FCircularProgress()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                context.theme.icons.circleAlert(context),
                const SizedBox(height: 12),
                Text(
                  l10n.kmsLoadError,
                  style: typography.body.md.copyWith(color: colors.error),
                ),
                const SizedBox(height: 6),
                Text(
                  localizeError(err, l10n),
                  textAlign: TextAlign.center,
                  style: typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
                const SizedBox(height: 16),
                FButton(
                  onPress: () {
                    ref.invalidate(childDetailProvider(childId));
                    ref.invalidate(childBarcodeSvgProvider(childId));
                    ref.invalidate(childQrCodeSvgProvider(childId));
                  },
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
