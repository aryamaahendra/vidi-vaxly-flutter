import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/initials_avatar.dart';
import '../providers/children_providers.dart';

/// KMS Card displaying child identification, demographic details, Wilayah,
/// primary guardian summary, and rendered Code 128 barcode + QR code SVGs.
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
      title: const Text('Copied Medical Record ID to clipboard'),
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final barcodeAsync = ref.watch(childBarcodeSvgProvider(child.id));
    final qrCodeAsync = ref.watch(childQrCodeSvgProvider(child.id));

    final primaryGuardian = child.guardians.isNotEmpty
        ? child.guardians.first
        : null;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: Header + Fullscreen action button
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InitialsAvatar(
                name: child.name,
                seed: child.medicalRecordId,
                size: 46,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      child.name,
                      key: const Key('kms_child_name'),
                      style: AppTheme.displayTextStyle(context, fontSize: 20),
                    ),
                    const SizedBox(height: 6),
                    // Medical Record ID pill with copy button
                    GestureDetector(
                      key: const Key('copy_mrid_button'),
                      onTap: () => _copyMedicalRecordId(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.paperAlt,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: tokens.borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            context.theme.icons.chevronRight(context),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                child.medicalRecordId,
                                key: const Key('kms_child_mrid'),
                                overflow: TextOverflow.ellipsis,
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: tokens.ink,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            context.theme.icons.check(context),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (allowFullscreen) ...[
                const SizedBox(width: 8),
                FButton.icon(
                  key: const Key('kms_fullscreen_button'),
                  variant: .secondary,
                  onPress: () {
                    context.push('/children/${child.id}/kms');
                  },
                  child: const Icon(FLucideIcons.maximize2),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          const FDivider(),
          const SizedBox(height: 16),

          // Demographics & Clinical Information
          Wrap(
            spacing: 16,
            runSpacing: 12,
            children: [
              _buildInfoItem(
                context,
                context.theme,
                label: 'Date of Birth',
                value: formatDate(child.dateOfBirth),
              ),
              _buildInfoItem(
                context,
                context.theme,
                label: 'Age',
                value: formatAge(child.dateOfBirth),
              ),
              _buildInfoItem(
                context,
                context.theme,
                label: 'Sex',
                value: child.sex == ChildSex.male ? 'Male' : 'Female',
              ),
              if (child.bloodType != null)
                _buildInfoItem(
                  context,
                  context.theme,
                  label: 'Blood Type',
                  value: child.bloodType!.toWire(),
                ),
              _buildInfoItem(
                context,
                context.theme,
                label: 'Wilayah',
                value: child.wilayah.name,
              ),
              if (primaryGuardian != null)
                _buildInfoItem(
                  context,
                  context.theme,
                  label: 'Guardian',
                  value:
                      '${primaryGuardian.name} (${primaryGuardian.relationshipType.name})',
                ),
            ],
          ),

          const SizedBox(height: 20),
          const FDivider(),
          const SizedBox(height: 16),

          // Barcode & QR Code Section with explicit safe bounds
          Row(
            children: [
              // Barcode Container (Flexible)
              Expanded(
                flex: 3,
                child: Container(
                  height: 84,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    // Why: high-contrast white surface required for reliable barcode scanning.
                    // Why: high-contrast white surface required for reliable QR scanning.
                    color: const Color(0xFFFFFFFF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.border),
                  ),
                  alignment: Alignment.center,
                  child: barcodeAsync.when(
                    data: (svgString) => SvgPicture.string(
                      svgString,
                      key: const Key('kms_barcode_svg'),
                      fit: BoxFit.contain,
                      height: 64,
                    ),
                    loading: () => const Center(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child: FCircularProgress(),
                      ),
                    ),
                    error: (_, _) => Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          FLucideIcons.qrCode,
                          size: 48,
                          color: tokens.inkMuted,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Barcode unavailable',
                          style: typography.body.xs.copyWith(
                            color: tokens.crimson,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // QR Code Container (Square)
              Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  // Why: high-contrast white surface required for reliable QR scanning.
                  color: const Color(0xFFFFFFFF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: colors.border),
                ),
                alignment: Alignment.center,
                child: qrCodeAsync.when(
                  data: (svgString) => SvgPicture.string(
                    svgString,
                    key: const Key('kms_qr_svg'),
                    fit: BoxFit.contain,
                    width: 72,
                    height: 72,
                  ),
                  loading: () => const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: FCircularProgress(),
                    ),
                  ),
                  error: (_, _) => context.theme.icons.circleAlert(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(
    BuildContext context,
    FThemeData theme, {
    required String label,
    required String value,
  }) {
    final tokens = context.visualTokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.typography.body.xs2.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
