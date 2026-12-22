import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/triage_providers.dart';
import '../../../../shared/widgets/app_surface_card.dart';

/// Callback signature when a barcode or QR code is detected or entered.
typedef BarcodeScannedCallback = void Function(String barcode);

/// Abstract boundary interface for scanner input.
///
/// This boundary abstracts camera scanning and manual input so that:
/// 1. Android/iOS devices can use real camera scanning via [MobileScanner].
/// 2. Desktop platforms (Linux, macOS, Windows) and environments without camera
///    hardware never crash or invoke unsupported native camera platform channels.
/// 3. Widget tests can inject custom scan callbacks or custom scanner widgets
///    without initializing camera plugins.
abstract class ScannerInputBoundary {
  /// Whether camera scanning is natively supported on the current platform.
  static bool get isCameraSupportedOnPlatform {
    if (kIsWeb) return true;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android || TargetPlatform.iOS => true,
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.fuchsia => false,
    };
  }
}

/// Injectable barcode scanner view with manual Medical Record ID fallback.
///
/// Matches the `Barcode / QR Lookup` card in `ScannerPage.tsx`:
/// - Header row with `Barcode / QR Lookup`.
/// - Collapsible camera viewfinder with dashed accent frame.
/// - Graceful camera-unavailable / permission-denied inline message.
/// - Manual `Medical Record ID or KMS URL` input (`IMN-2026-0401`) and search button.
/// - Full-width primary `Use Camera` / `Stop Camera` button below the input row.
class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({
    super.key,
    required this.onBarcodeScanned,
    this.lookupState = const TriageLookupIdle(),
    this.controller,
    this.initialManualId = '',
    this.enableCameraOnSupportedPlatforms = true,
    this.customCameraBuilder,
    this.autofocusInput = false,
  });

  /// Called when a code is scanned by camera or submitted via manual input.
  final BarcodeScannedCallback onBarcodeScanned;

  /// Current triage lookup state used to display in-progress / completion feedback.
  final TriageLookupState lookupState;

  /// Optional external controller so parent screens can sync or clear the input.
  final TextEditingController? controller;

  /// Optional initial value for manual input field.
  final String initialManualId;

  /// Whether camera scanning is enabled on supported platforms.
  final bool enableCameraOnSupportedPlatforms;

  /// Test injection builder to override camera view in widget tests.
  final Widget Function(BuildContext context, BarcodeScannedCallback onScan)?
  customCameraBuilder;

  /// Whether the manual input text field should be auto-focused.
  final bool autofocusInput;

  @override
  State<BarcodeScannerView> createState() => _BarcodeScannerViewState();
}

class _BarcodeScannerViewState extends State<BarcodeScannerView> {
  late final TextEditingController _textController;
  late final bool _ownsController;
  late final FocusNode _focusNode;
  AppLifecycleListener? _lifecycleListener;
  MobileScannerController? _cameraController;
  late bool _cameraActive;
  // Resolve the message on rebuild because tabs retain state across locale changes.
  String Function(AppLocalizations)? _cameraError;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _textController =
        widget.controller ??
        TextEditingController(text: widget.initialManualId);
    _focusNode = FocusNode();

    // Start camera active only when a custom test camera builder is injected;
    // otherwise wait for the clinician to tap "Use Camera" (matching ScannerPage).
    _cameraActive = widget.customCameraBuilder != null;

    _lifecycleListener = AppLifecycleListener(
      onInactive: _stopCamera,
      onPause: _stopCamera,
    );
  }

  @override
  void didUpdateWidget(covariant BarcodeScannerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final wasLoading = oldWidget.lookupState is TriageLookupLoading;
    final isCompleted =
        widget.lookupState is TriageLookupFound ||
        widget.lookupState is TriageLookupNotFound ||
        widget.lookupState is TriageLookupError;
    // Close the camera once a scan/lookup finishes (success or failure).
    if (wasLoading && isCompleted && _cameraActive) {
      _cameraController?.dispose();
      _cameraController = null;
      _cameraActive = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // StatefulShellRoute.indexedStack disables TickerMode on inactive tabs.
    if (!TickerMode.valuesOf(context).enabled) {
      _stopCamera();
    }
  }

  void _initCameraController() {
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  void _stopCamera() {
    if (!_cameraActive || widget.customCameraBuilder != null) return;
    _cameraController?.dispose();
    _cameraController = null;
    if (mounted) {
      setState(() {
        _cameraActive = false;
      });
    }
  }

  @override
  void dispose() {
    _lifecycleListener?.dispose();
    _cameraController?.dispose();
    if (_ownsController) {
      _textController.dispose();
    }
    _focusNode.dispose();
    super.dispose();
  }

  bool get _isLoading => widget.lookupState is TriageLookupLoading;

  void _submitManual() {
    if (_isLoading) return;
    widget.onBarcodeScanned(_textController.text.trim());
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isLoading) return;
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue ?? barcode.displayValue;
      if (rawValue != null && rawValue.trim().isNotEmpty) {
        HapticFeedback.mediumImpact();
        widget.onBarcodeScanned(rawValue.trim());
        break;
      }
    }
  }

  void _toggleCamera() {
    if (_cameraActive) {
      _cameraController?.dispose();
      _cameraController = null;
      setState(() {
        _cameraActive = false;
      });
      return;
    }

    setState(() {
      _cameraError = null;
    });

    final canUseCamera =
        (ScannerInputBoundary.isCameraSupportedOnPlatform &&
            widget.enableCameraOnSupportedPlatforms) ||
        widget.customCameraBuilder != null;

    if (!canUseCamera) {
      setState(() {
        _cameraError = (strings) => strings.scanCameraUnavailable;
      });
      return;
    }

    if (widget.customCameraBuilder == null) {
      _initCameraController();
    }
    setState(() {
      _cameraActive = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header: Title
          Text(
            context.l10n.scanBarcodeLookupTitle,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: theme.typography.body.md.fontSize,
            ),
          ),
          const SizedBox(height: 12),

          // Camera Preview (when active)
          if (_cameraActive) ...[
            Container(
              height: 176,
              decoration: BoxDecoration(
                color: tokens.cameraSurface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (widget.customCameraBuilder != null)
                    widget.customCameraBuilder!(
                      context,
                      widget.onBarcodeScanned,
                    )
                  else if (_cameraController != null)
                    MobileScanner(
                      controller: _cameraController,
                      onDetect: _onDetect,
                      errorBuilder: (context, error) {
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (mounted && _cameraActive) {
                            _cameraController?.dispose();
                            _cameraController = null;
                            setState(() {
                              _cameraActive = false;
                              final code = error.errorCode;
                              _cameraError = (strings) =>
                                  cameraErrorMessageForCode(
                                    code,
                                    l10n: strings,
                                  );
                            });
                          }
                        });
                        return const SizedBox.shrink();
                      },
                    ),
                  // Dashed viewfinder frame
                  IgnorePointer(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: CustomPaint(
                        painter: _DashedRectPainter(
                          color: tokens.primary,
                          radius: tokens.innerRadius,
                          strokeWidth: 1.5,
                        ),
                      ),
                    ),
                  ),
                  // In-progress overlay when a scanned code is being looked up
                  if (_isLoading)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surfaceGlass,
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
                              const SizedBox(
                                width: 14,
                                height: 14,
                                child: FCircularProgress(size: .sm),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  context.l10n.scanCodeCaptured,
                                  textAlign: TextAlign.center,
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
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],

          if (_cameraError != null) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                _cameraError!(context.l10n),
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w500,
                  color: tokens.inkMuted,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Manual Medical Record ID or KMS URL Input + Search Button
          Text(
            context.l10n.scanManualInputLabel,
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 8),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: FTextField(
                    key: const Key('scanner_manual_input_field'),
                    control: FTextFieldControl.managed(
                      controller: _textController,
                      onChange: (_) => setState(() {}),
                    ),
                    focusNode: _focusNode,
                    autofocus: widget.autofocusInput,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.characters,
                    hint: 'IMN-2026-0401',
                    onSubmit: (_) => _submitManual(),
                  ),
                ),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: FButton.icon(
                      key: const Key('scanner_manual_submit_button'),
                      onPress: _isLoading ? null : _submitManual,
                      child: Semantics(
                        label: _isLoading
                            ? context.l10n.scanSearchingMridSemantics
                            : context.l10n.scanLookupMridSemantics,
                        child: _isLoading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: FCircularProgress(size: .sm),
                              )
                            : Icon(
                                RemixIcons.search_line,
                                size: 16,
                                color: tokens.onPrimary,
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _ScannerCameraButton(
            key: const Key('scanner_camera_toggle_button'),
            cameraActive: _cameraActive,
            onPress: _toggleCamera,
          ),
          if (widget.lookupState is! TriageLookupIdle) ...[
            const SizedBox(height: 12),
            _ScannerStatusFeedback(lookupState: widget.lookupState),
          ],
        ],
      ),
    );
  }
}

/// Inline status strip showing whether a scan/search is in progress or complete.
class _ScannerStatusFeedback extends StatelessWidget {
  const _ScannerStatusFeedback({required this.lookupState});

  final TriageLookupState lookupState;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    final (
      Color bg,
      Color fg,
      Widget leading,
      String message,
    ) = switch (lookupState) {
      TriageLookupIdle() => (
        tokens.surface,
        tokens.ink,
        const SizedBox.shrink(),
        '',
      ),
      TriageLookupLoading(:final medicalRecordId) => (
        tokens.skySoft,
        tokens.skyText,
        const SizedBox(
          width: 16,
          height: 16,
          child: FCircularProgress(size: .sm),
        ),
        context.l10n.scanSearchingFor(medicalRecordId),
      ),
      TriageLookupFound(:final triage) => (
        tokens.primarySoft,
        tokens.primarySoftText,
        Icon(
          RemixIcons.checkbox_circle_line,
          size: 16,
          color: tokens.primarySoftText,
        ),
        context.l10n.scanLookupCompleteFound(
          triage.name,
          triage.medicalRecordId,
        ),
      ),
      TriageLookupNotFound(:final medicalRecordId) => (
        tokens.ochreSoft,
        tokens.warnText,
        Icon(RemixIcons.alert_line, size: 16, color: tokens.warnText),
        context.l10n.scanLookupCompleteNotFound(medicalRecordId),
      ),
      TriageLookupError(:final error, :final message) => (
        tokens.coralSoft,
        tokens.crimson,
        Icon(RemixIcons.error_warning_line, size: 16, color: tokens.crimson),
        context.l10n.scanLookupFailed(
          localizeError(error ?? Exception(message), context.l10n),
        ),
      ),
    };

    if (lookupState is TriageLookupIdle) {
      return const SizedBox.shrink();
    }

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('scanner_status_feedback'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(tokens.innerRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: fg,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerCameraButton extends StatelessWidget {
  const _ScannerCameraButton({
    super.key,
    required this.cameraActive,
    required this.onPress,
  });

  final bool cameraActive;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    return FTappable(
      onPress: onPress,
      builder: (_, _, child) => child!,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: tokens.primary,
          borderRadius: BorderRadius.circular(tokens.buttonRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              cameraActive
                  ? RemixIcons.camera_off_line
                  : RemixIcons.camera_line,
              size: 16,
              color: tokens.onPrimary,
            ),
            const SizedBox(width: 6),
            Text(
              cameraActive
                  ? context.l10n.scanStopCamera
                  : context.l10n.scanUseCamera,
              style: typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.onPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashLength = 8.0;
    const dashGap = 6.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance = next + dashGap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}

/// Maps [MobileScannerErrorCode] to an actionable clinician-facing fallback message.
@visibleForTesting
String cameraErrorMessageForCode(
  MobileScannerErrorCode code, {
  AppLocalizations? l10n,
}) => switch (code) {
  MobileScannerErrorCode.permissionDenied =>
    l10n?.scanCameraPermissionDenied ??
        'Camera permission denied. Enter the Medical Record ID manually below.',
  MobileScannerErrorCode.unsupported => l10n?.scanCameraUnsupported ?? 'Camera scanning is unsupported on this device. Enter the Medical Record ID manually below.',
  MobileScannerErrorCode.controllerAlreadyInitialized ||
  MobileScannerErrorCode.controllerDisposed ||
  MobileScannerErrorCode.controllerUninitialized ||
  MobileScannerErrorCode.controllerInitializing ||
  MobileScannerErrorCode.controllerNotAttached ||
  MobileScannerErrorCode.genericError => l10n?.scanCameraFailed ?? 'Camera failed to start. Try again or enter the Medical Record ID manually below.',
};
