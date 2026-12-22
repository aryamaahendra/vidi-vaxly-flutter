import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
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
/// Matches `ScannerPage.tsx` 1-to-1 on compact screens while preserving the
/// two-column side-by-side workspace on expanded/desktop viewports.
class ScanScreen extends ConsumerStatefulWidget {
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

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _manualController = TextEditingController();

  @override
  void dispose() {
    _manualController.dispose();
    super.dispose();
  }

  void _onBarcodeScanned(String rawBarcode) {
    final trimmed = rawBarcode.trim();
    if (trimmed.isEmpty) return;

    // If the barcode contains a full URL, extract the last path segment as the ID.
    final uri = Uri.tryParse(trimmed);
    final idToLookup =
        (uri != null && uri.hasScheme && uri.pathSegments.isNotEmpty)
        ? uri.pathSegments.last
        : trimmed;

    // Sync the scanned ID into the manual input so the clinician sees what was scanned.
    _manualController.text = idToLookup;
    ref.read(triageLookupProvider.notifier).lookup(idToLookup);
  }

  void _resetScan() {
    _manualController.clear();
    ref.read(triageLookupProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final triageState = ref.watch(triageLookupProvider);

    ref.listen<TriageLookupState>(triageLookupProvider, (prev, next) {
      if (prev is TriageLookupLoading && next is TriageLookupFound) {
        HapticFeedback.lightImpact();
      }
    });

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: ResponsiveBuilder(
          compact: _buildCompactLayout(context, triageState),
          expanded: _buildExpandedLayout(context, triageState),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, TriageLookupState triageState) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            context.l10n.scanTitle,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: 20,
              letterSpacing: -0.3,
            ),
          ),
        ),
        if (triageState is! TriageLookupIdle) ...[
          const SizedBox(width: 12),
          FTappable(
            key: const Key('scan_screen_reset_appbar_button'),
            onPress: _resetScan,
            builder: (_, _, child) => child!,
            child: Container(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(RemixIcons.refresh_line, size: 16, color: tokens.ink),
                  const SizedBox(width: 4),
                  Text(
                    context.l10n.scanNewScan,
                    style: typography.body.xs.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Compact/medium layout (<840px): single-column stack matching `ScannerPage.tsx`.
  Widget _buildCompactLayout(
    BuildContext context,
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
            _buildHeader(context, triageState),
            const SizedBox(height: 20),
            BarcodeScannerView(
              controller: _manualController,
              onBarcodeScanned: _onBarcodeScanned,
              lookupState: triageState,
              customCameraBuilder: widget.customCameraBuilder,
              enableCameraOnSupportedPlatforms:
                  widget.enableCameraOnSupportedPlatforms,
            ),
            const SizedBox(height: 20),
            _buildTriageStateContent(context, triageState),
            const SizedBox(height: 20),
            RecentChildrenQuickPick(
              onSelectChild: (child) {
                _manualController.text = child.medicalRecordId;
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

  /// Expanded/Desktop layout (>=840px): header + two-column side-by-side view.
  Widget _buildExpandedLayout(
    BuildContext context,
    TriageLookupState triageState,
  ) {
    return ContentConstraint(
      maxWidth: 1400,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, triageState),
            const SizedBox(height: 20),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 5,
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          BarcodeScannerView(
                            controller: _manualController,
                            onBarcodeScanned: _onBarcodeScanned,
                            lookupState: triageState,
                            customCameraBuilder: widget.customCameraBuilder,
                            enableCameraOnSupportedPlatforms:
                                widget.enableCameraOnSupportedPlatforms,
                          ),
                          const SizedBox(height: 20),
                          RecentChildrenQuickPick(
                            onSelectChild: (child) {
                              _manualController.text = child.medicalRecordId;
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
                  Expanded(
                    flex: 6,
                    child: SingleChildScrollView(
                      child: _buildTriageStateContent(
                        context,
                        triageState,
                        isExpanded: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriageStateContent(
    BuildContext context,
    TriageLookupState triageState, {
    bool isExpanded = false,
  }) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return switch (triageState) {
      TriageLookupIdle() => _IdleTriagePrompt(isExpanded: isExpanded),
      TriageLookupLoading(:final medicalRecordId) => Semantics(
        liveRegion: true,
        child: AppSurfaceCard(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FCircularProgress(),
                const SizedBox(height: 8),
                Text(
                  context.l10n.scanLookingUp(medicalRecordId),
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    color: tokens.inkMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
      TriageLookupFound(:final triage) => TriageSummaryCard(
        triage: triage,
        onReset: _resetScan,
      ),
      TriageLookupNotFound(:final medicalRecordId, :final isOfflineMiss) =>
        TriageNotFoundCard(
          medicalRecordId: medicalRecordId,
          isOfflineMiss: isOfflineMiss,
          onRetry: isOfflineMiss
              ? () => ref
                    .read(triageLookupProvider.notifier)
                    .lookup(medicalRecordId)
              : null,
          onScanAgain: _resetScan,
          onWalkInVisit: ref.watch(connectivityProvider).isEffectivelyOnline
              ? null
              : () => context.push(
                  '/scan/walk-in/${Uri.encodeComponent(medicalRecordId)}',
                ),
        ),
      TriageLookupError(:final error, :final message) => Semantics(
        liveRegion: true,
        child: AppSurfaceCard(
          padding: const EdgeInsets.all(16),
          color: tokens.coralSoft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                localizeError(error ?? Exception(message), context.l10n),
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.crimson,
                ),
              ),
              const SizedBox(height: 8),
              FButton(
                variant: .outline,
                onPress: _resetScan,
                child: Text(
                  context.l10n.commonReset,
                  style: theme.typography.body.xs.copyWith(
                    fontWeight: FontWeight.w600,
                    color: tokens.ink,
                  ),
                ),
              ),
            ],
          ),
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
      padding: EdgeInsets.all(isExpanded ? 40 : 20),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.scanReadyTitle,
              style: theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.scanReadySubtitle,
              style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
