import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../providers/children_providers.dart';
import '../widgets/kms_card.dart';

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

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        leading: IconButton(
          key: const Key('fullscreen_kms_back_button'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/children/$childId');
            }
          },
        ),
        title: const Text(
          'KMS Card Scanner View',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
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
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 8),

                      // Medical Record ID Pill with tap-to-copy
                      Center(
                        child: InkWell(
                          key: const Key('fullscreen_copy_mrid'),
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(text: child.medicalRecordId),
                            );
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Copied Medical Record ID to clipboard',
                                ),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade400),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.badge_outlined,
                                  size: 18,
                                  color: Colors.black87,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  child.medicalRecordId,
                                  key: const Key('fullscreen_child_mrid'),
                                  style: AppTheme.monoTextStyle(
                                    context,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(
                                  Icons.copy_rounded,
                                  size: 16,
                                  color: Colors.black54,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),
                      Text(
                        'DOB: ${KmsCard.formatDate(child.dateOfBirth)} (${KmsCard.formatAge(child.dateOfBirth)}) • ${child.wilayah.name}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 32),

                      // High Contrast QR Code
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'QR CODE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: Colors.black54,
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
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (_, _) => const Center(
                                  child: Icon(
                                    Icons.error_outline,
                                    size: 48,
                                    color: Colors.red,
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
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Colors.grey.shade300,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withAlpha(15),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'CODE 128 BARCODE',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1.2,
                                color: Colors.black54,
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
                                loading: () => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                error: (_, _) => const Center(
                                  child: Icon(
                                    Icons.error_outline,
                                    size: 48,
                                    color: Colors.red,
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
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                const SizedBox(height: 12),
                Text(
                  'Failed to load KMS card',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () {
                    ref.invalidate(childDetailProvider(childId));
                    ref.invalidate(childBarcodeSvgProvider(childId));
                    ref.invalidate(childQrCodeSvgProvider(childId));
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
