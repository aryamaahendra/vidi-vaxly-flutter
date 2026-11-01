import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/child_guardian.dart';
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
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Copied Medical Record ID to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final barcodeAsync = ref.watch(childBarcodeSvgProvider(child.id));
    final qrCodeAsync = ref.watch(childQrCodeSvgProvider(child.id));

    final primaryGuardian = child.guardians.isNotEmpty
        ? child.guardians.first
        : null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant.withAlpha(120)),
      ),
      color: colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top row: Header + Fullscreen action button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        child.name,
                        key: const Key('kms_child_name'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Medical Record ID pill with copy button
                      InkWell(
                        key: const Key('copy_mrid_button'),
                        onTap: () => _copyMedicalRecordId(context),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest
                                .withAlpha(150),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withAlpha(100),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.badge_outlined,
                                size: 16,
                                color: colorScheme.primary,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  child.medicalRecordId,
                                  key: const Key('kms_child_mrid'),
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontFamily: 'monospace',
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                Icons.copy_rounded,
                                size: 14,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (allowFullscreen) ...[
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    key: const Key('kms_fullscreen_button'),
                    tooltip: 'Fullscreen KMS',
                    icon: const Icon(Icons.fullscreen_rounded),
                    onPressed: () {
                      context.push('/children/${child.id}/kms');
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 16),

            // Demographics & Clinical Information
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                _buildInfoItem(
                  theme,
                  label: 'Date of Birth',
                  value: formatDate(child.dateOfBirth),
                  icon: Icons.cake_outlined,
                ),
                _buildInfoItem(
                  theme,
                  label: 'Age',
                  value: formatAge(child.dateOfBirth),
                  icon: Icons.hourglass_top_outlined,
                ),
                _buildInfoItem(
                  theme,
                  label: 'Sex',
                  value: child.sex == ChildSex.male ? 'Male' : 'Female',
                  icon: child.sex == ChildSex.male
                      ? Icons.male_rounded
                      : Icons.female_rounded,
                ),
                if (child.bloodType != null)
                  _buildInfoItem(
                    theme,
                    label: 'Blood Type',
                    value: child.bloodType!.toWire(),
                    icon: Icons.bloodtype_outlined,
                  ),
                _buildInfoItem(
                  theme,
                  label: 'Wilayah',
                  value: child.wilayah.name,
                  icon: Icons.location_on_outlined,
                ),
                if (primaryGuardian != null)
                  _buildInfoItem(
                    theme,
                    label: 'Guardian',
                    value:
                        '${primaryGuardian.name} (${primaryGuardian.relationshipType.name})',
                    icon: Icons.family_restroom_outlined,
                  ),
              ],
            ),

            const SizedBox(height: 20),
            const Divider(height: 1),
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
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.grey.shade300),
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      error: (_, _) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.barcode_reader,
                            size: 20,
                            color: colorScheme.error,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Barcode unavailable',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.error,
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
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
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                    error: (_, _) => Icon(
                      Icons.qr_code_2_rounded,
                      size: 32,
                      color: colorScheme.error,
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

  Widget _buildInfoItem(
    ThemeData theme, {
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, size: 16, color: theme.colorScheme.primary),
        const SizedBox(width: 6),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                value,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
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
