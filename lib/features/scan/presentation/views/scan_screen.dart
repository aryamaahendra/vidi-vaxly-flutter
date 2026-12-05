import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/utils/breakpoints.dart';
import '../../../../shared/providers/triage_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../widgets/barcode_scanner_view.dart';
import '../widgets/recent_children_quick_pick.dart';
import '../widgets/triage_not_found_card.dart';
import '../widgets/triage_summary_card.dart';

/// Clinical Barcode/QR Scanner & Triage Screen (`/scan`).
///
/// Implements responsive layout:
/// - Compact (< 600px): stacked single-column scrollable view.
/// - Medium (600 - 839px): stacked or constrained view.
/// - Expanded / Desktop (>= 840px): two-column side-by-side view:
///   - Left: Scanner input boundary & manual lookup form + Recent Children quick-pick.
///   - Right: Resolved clinical triage summary or idle/scanning placeholder.
class ScanScreen extends ConsumerWidget {
  const ScanScreen({
    super.key,
    this.customCameraBuilder,
    this.enableCameraOnSupportedPlatforms = true,
  });

  /// Optional camera builder override for tests.
  final Widget Function(BuildContext context, BarcodeScannedCallback onScan)?
  customCameraBuilder;

  /// Whether camera scanning is enabled on supported platforms.
  final bool enableCameraOnSupportedPlatforms;

  void _onBarcodeScanned(WidgetRef ref, String rawBarcode) {
    // If the barcode contains a full URL, extract the last path segment as the ID
    final uri = Uri.tryParse(rawBarcode);
    final idToLookup = (uri != null && uri.pathSegments.isNotEmpty)
        ? uri.pathSegments.last
        : rawBarcode;

    ref.read(triageLookupProvider.notifier).lookup(idToLookup);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final triageState = ref.watch(triageLookupProvider);

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (triageState is! TriageLookupIdle)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FTooltip(
                    tipBuilder: (context, _) => const Text('Reset lookup'),
                    child: FButton.icon(
                      key: const Key('scan_screen_reset_appbar_button'),
                      variant: .ghost,
                      size: .lg,
                      onPress: () {
                        ref.read(triageLookupProvider.notifier).reset();
                      },
                      child: const Icon(FLucideIcons.refreshCw),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: ResponsiveBuilder(
                compact: _buildCompactLayout(context, ref, triageState),
                expanded: _buildExpandedLayout(context, ref, triageState),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Compact layout (<840px): Single-column stacked view with natural scroll.
  Widget _buildCompactLayout(
    BuildContext context,
    WidgetRef ref,
    TriageLookupState triageState,
  ) {
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        top: 16,
        bottom: context.floatingDockBottomPadding,
      ),
      child: ContentConstraint(
        maxWidth: 600,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Scanner & manual input
            BarcodeScannerView(
              onBarcodeScanned: (code) => _onBarcodeScanned(ref, code),
              customCameraBuilder: customCameraBuilder,
              enableCameraOnSupportedPlatforms:
                  enableCameraOnSupportedPlatforms,
            ),
            const SizedBox(height: 16),

            // Triage state resolution
            _buildTriageStateContent(context, ref, triageState),
            const SizedBox(height: 16),

            // Recent children quick-pick
            RecentChildrenQuickPick(
              onSelectChild: (child) {
                ref
                    .read(triageLookupProvider.notifier)
                    .lookup(child.medicalRecordId);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Expanded/Desktop layout (>=840px): Two-column side-by-side view.
  Widget _buildExpandedLayout(
    BuildContext context,
    WidgetRef ref,
    TriageLookupState triageState,
  ) {
    return ContentConstraint(
      maxWidth: 1400,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column: Scanner + Manual Input + Recent Quick-Pick
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BarcodeScannerView(
                      onBarcodeScanned: (code) => _onBarcodeScanned(ref, code),
                      customCameraBuilder: customCameraBuilder,
                      enableCameraOnSupportedPlatforms:
                          enableCameraOnSupportedPlatforms,
                    ),
                    const SizedBox(height: 16),
                    RecentChildrenQuickPick(
                      onSelectChild: (child) {
                        ref
                            .read(triageLookupProvider.notifier)
                            .lookup(child.medicalRecordId);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 24),

            // Right Column: Triage Result or Idle/Scanning State
            Expanded(
              flex: 6,
              child: SingleChildScrollView(
                child: _buildTriageStateContent(
                  context,
                  ref,
                  triageState,
                  isExpanded: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriageStateContent(
    BuildContext context,
    WidgetRef ref,
    TriageLookupState triageState, {
    bool isExpanded = false,
  }) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return switch (triageState) {
      TriageLookupIdle() => _IdleTriagePrompt(isExpanded: isExpanded),
      TriageLookupLoading(:final medicalRecordId) => AppSurfaceCard(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FCircularProgress(),
              const SizedBox(height: 16),
              Text(
                'Looking up Medical Record ID:',
                style: theme.typography.body.sm.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                medicalRecordId,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
      ),
      TriageLookupFound(:final triage) => TriageSummaryCard(
        triage: triage,
        onReset: () => ref.read(triageLookupProvider.notifier).reset(),
      ),
      TriageLookupNotFound(:final medicalRecordId) => TriageNotFoundCard(
        medicalRecordId: medicalRecordId,
        onScanAgain: () => ref.read(triageLookupProvider.notifier).reset(),
      ),
      TriageLookupError(:final message, :final medicalRecordId) =>
        AppSurfaceCard(
          padding: const EdgeInsets.all(24),
          borderColor: tokens.borderColor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    FLucideIcons.circleAlert,
                    color: tokens.crimson,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Triage Lookup Failed',
                      style: AppTheme.displayTextStyle(
                        context,
                        fontSize: 16,
                        color: tokens.crimson,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.typography.body.sm.copyWith(color: tokens.ink),
              ),
              if (medicalRecordId != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Attempted ID: $medicalRecordId',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: FButton(
                  variant: .secondary,
                  prefix: const Icon(FLucideIcons.refreshCw),
                  onPress: () {
                    if (medicalRecordId != null) {
                      ref
                          .read(triageLookupProvider.notifier)
                          .lookup(medicalRecordId);
                    } else {
                      ref.read(triageLookupProvider.notifier).reset();
                    }
                  },
                  child: const Text('Retry Lookup'),
                ),
              ),
            ],
          ),
        ),
    };
  }
}

class _IdleTriagePrompt extends StatelessWidget {
  const _IdleTriagePrompt({this.isExpanded = false});

  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;
    return AppSurfaceCard(
      padding: EdgeInsets.all(isExpanded ? 48 : 24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FLucideIcons.scanLine,
              size: isExpanded ? 56 : 40,
              color: tokens.inkMuted.withValues(alpha: 0.65),
            ),
            const SizedBox(height: 16),
            Text(
              'Ready to Triage',
              style: AppTheme.displayTextStyle(
                context,
                fontSize: 16,
                color: tokens.inkMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Scan a KMS Card barcode/QR, enter a Medical Record ID, or pick a child from the recent list to view immunization and triage summary.',
              style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
