import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/children_providers.dart';

/// KMS Identification Card matching ChildDetailPage.tsx:
/// Header with Fullscreen KMS button, QR code on left, Copy MRID + Code 128 barcode on right.
class KmsCard extends ConsumerWidget {
  const KmsCard({super.key, required this.child, this.allowFullscreen = true});

  final ChildDetail child;
  final bool allowFullscreen;

  static String formatAge(DateTime dob) {
    final now = DateTime.now();
    int months = (now.year - dob.year) * 12 + now.month - dob.month;
    if (now.day < dob.day) months--;
    if (months < 0) months = 0;

    final years = months ~/ 12;
    final remainingMonths = months % 12;

    if (years == 0) {
      return '$months mos';
    } else if (remainingMonths == 0) {
      return '$years yrs';
    } else {
      return '$years yrs $remainingMonths mos';
    }
  }

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  void _copyMedicalRecordId(BuildContext context) {
    Clipboard.setData(ClipboardData(text: child.medicalRecordId));
    showFToast(
      context: context,
      title: LocalizedText((l10n) => l10n.kmsCopiedMrid),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final barcodeAsync = ref.watch(childBarcodeSvgProvider(child.id));
    final qrCodeAsync = ref.watch(childQrCodeSvgProvider(child.id));

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.kmsCardTitle,
                  style: AppTheme.displayTextStyle(
                    context,
                    fontSize: 16,
                    color: tokens.ink,
                  ),
                ),
              ),
              if (allowFullscreen) ...[
                const SizedBox(width: 8),
                FTappable(
                  key: const Key('kms_fullscreen_button'),
                  onPress: () => context.push('/children/${child.id}/kms'),
                  builder: (_, _, child) => child!,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 38),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.ochreSoft,
                      borderRadius: BorderRadius.circular(tokens.buttonRadius),
                      border: Border.all(
                        color: tokens.borderColor,
                        width: tokens.borderWidth,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          FLucideIcons.maximize2,
                          size: 14,
                          color: tokens.warnText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          l10n.kmsFullscreenButton,
                          style: typography.body.xs.copyWith(
                            fontWeight: FontWeight.w700,
                            color: tokens.warnText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // QR Code Box (high-contrast white background for reliable scanning)
              Container(
                width: 108,
                height: 108,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(tokens.inputRadius),
                  border: Border.all(color: tokens.borderColor),
                ),
                alignment: Alignment.center,
                child: qrCodeAsync.when(
                  data: (svgString) => SvgPicture.string(
                    svgString,
                    key: const Key('kms_qr_svg'),
                    fit: BoxFit.contain,
                    width: 96,
                    height: 96,
                  ),
                  loading: () => const SizedBox(
                    width: 20,
                    height: 20,
                    child: FCircularProgress(),
                  ),
                  error: (_, _) => Icon(
                    FLucideIcons.alertCircle,
                    size: 24,
                    color: tokens.crimson,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FTappable(
                      key: const Key('copy_mrid_button'),
                      onPress: () => _copyMedicalRecordId(context),
                      builder: (_, _, child) => child!,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 36),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.paper,
                          borderRadius: BorderRadius.circular(
                            tokens.buttonRadius,
                          ),
                          border: Border.all(
                            color: tokens.borderColor,
                            width: tokens.borderWidth,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                child.medicalRecordId,
                                key: const Key('kms_child_mrid'),
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Icon(
                              FLucideIcons.copy,
                              size: 14,
                              color: tokens.ink,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Code 128 Barcode Box (high-contrast white background for reliable scanning)
                    Container(
                      height: 56,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFFFF),
                        borderRadius: BorderRadius.circular(tokens.innerRadius),
                        border: Border.all(color: tokens.borderColor),
                      ),
                      alignment: Alignment.center,
                      child: barcodeAsync.when(
                        data: (svgString) => SvgPicture.string(
                          svgString,
                          key: const Key('kms_barcode_svg'),
                          fit: BoxFit.contain,
                          height: 44,
                        ),
                        loading: () => const SizedBox(
                          width: 20,
                          height: 20,
                          child: FCircularProgress(),
                        ),
                        error: (_, _) => Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              FLucideIcons.qrCode,
                              size: 20,
                              color: tokens.inkMuted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                l10n.kmsBarcodeUnavailable,
                                overflow: TextOverflow.ellipsis,
                                style: typography.body.xs.copyWith(
                                  color: tokens.crimson,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
