import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../app/theme.dart';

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
/// Supports:
/// - Live camera scanning on mobile platforms with torch and camera switch toggles.
/// - Desktop and permission-denied graceful fallback without camera invocation.
/// - Auto-focused text field for manual ID entry (`IMN-YYYY-NNNN`) and USB/Bluetooth
///   barcode keyboard wedges (capturing Enter key submission).
/// - Injectable [onBarcodeScanned] and optional [customCameraBuilder] for unit/widget tests.
class BarcodeScannerView extends StatefulWidget {
  const BarcodeScannerView({
    super.key,
    required this.onBarcodeScanned,
    this.initialManualId = '',
    this.enableCameraOnSupportedPlatforms = true,
    this.customCameraBuilder,
    this.autofocusInput = true,
  });

  /// Called when a code is scanned by camera or submitted via manual input.
  final BarcodeScannedCallback onBarcodeScanned;

  /// Optional initial value for manual input field.
  final String initialManualId;

  /// Whether camera scanning should be active by default if platform supports it.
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
  late final FocusNode _focusNode;
  MobileScannerController? _cameraController;
  late bool _cameraActive;
  bool _cameraPermissionDenied = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: widget.initialManualId);
    _focusNode = FocusNode();

    final canUseCamera =
        ScannerInputBoundary.isCameraSupportedOnPlatform &&
        widget.enableCameraOnSupportedPlatforms;
    _cameraActive = canUseCamera;

    if (canUseCamera && widget.customCameraBuilder == null) {
      _initCameraController();
    }
  }

  void _initCameraController() {
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _submitManual() {
    final value = _textController.text.trim();
    if (value.isNotEmpty) {
      widget.onBarcodeScanned(value);
    }
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue ?? barcode.displayValue;
      if (rawValue != null && rawValue.trim().isNotEmpty) {
        widget.onBarcodeScanned(rawValue.trim());
        break;
      }
    }
  }

  void _toggleCamera() {
    if (!ScannerInputBoundary.isCameraSupportedOnPlatform) return;

    setState(() {
      _cameraActive = !_cameraActive;
      if (_cameraActive &&
          _cameraController == null &&
          widget.customCameraBuilder == null) {
        _initCameraController();
      } else if (!_cameraActive) {
        _cameraController?.dispose();
        _cameraController = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final tokens = context.visualTokens;
    final isPlatformCameraSupported =
        ScannerInputBoundary.isCameraSupportedOnPlatform;

    return FCard(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header: Title & Camera Toggle
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colors.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    FLucideIcons.scanLine,
                    color: theme.colors.secondaryForeground,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KMS Barcode & QR Scanner',
                        style: theme.typography.body.md.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        isPlatformCameraSupported
                            ? 'Scan KMS card barcode/QR or enter Medical Record ID'
                            : 'Manual lookup & handheld scanner mode (Desktop)',
                        style: theme.typography.body.xs.copyWith(
                          color: theme.colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPlatformCameraSupported)
                  FButton.icon(
                    key: const Key('scanner_camera_toggle_button'),
                    variant: .ghost,
                    size: .lg,
                    onPress: _toggleCamera,
                    child: Icon(
                      _cameraActive
                          ? FLucideIcons.video
                          : FLucideIcons.videoOff,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),

            // Camera View Section (when enabled and supported or mocked)
            if (_cameraActive &&
                (isPlatformCameraSupported ||
                    widget.customCameraBuilder != null)) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 220,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (widget.customCameraBuilder != null)
                        widget.customCameraBuilder!(
                          context,
                          widget.onBarcodeScanned,
                        )
                      else if (_cameraPermissionDenied)
                        _buildPermissionDeniedView(theme)
                      else if (_cameraController != null)
                        MobileScanner(
                          controller: _cameraController,
                          onDetect: _onDetect,
                          errorBuilder: (context, error) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && !_cameraPermissionDenied) {
                                setState(() {
                                  _cameraPermissionDenied = true;
                                });
                              }
                            });
                            return _buildPermissionDeniedView(theme);
                          },
                        ),
                      // Viewfinder overlay guideline
                      IgnorePointer(
                        child: Container(
                          width: 200,
                          height: 120,
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: theme.colors.primary.withValues(
                                alpha: 0.8,
                              ),
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      // Live indicator chip
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colors.foreground.withValues(
                              alpha: 0.75,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: tokens.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'LIVE',
                                style: theme.typography.body.xs3.copyWith(
                                  color: theme.colors.primaryForeground,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Manual Medical Record ID Input Field & Submit
            Text(
              'Manual Lookup / Handheld Wedge Scanner',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 6),
            Row(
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
                    hint: 'IMN-YYYY-NNNN',
                    prefixBuilder: (context, style, states) => const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: Icon(FLucideIcons.idCard, size: 18),
                    ),
                    suffixBuilder: _textController.text.isNotEmpty
                        ? (context, style, states) => FButton.icon(
                            variant: .ghost,
                            onPress: () {
                              _textController.clear();
                              setState(() {});
                            },
                            child: const Icon(FLucideIcons.x, size: 16),
                          )
                        : null,
                    onSubmit: (_) => _submitManual(),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: FButton(
                    key: const Key('scanner_manual_submit_button'),
                    onPress: _textController.text.trim().isEmpty
                        ? null
                        : _submitManual,
                    prefix: const Icon(FLucideIcons.search),
                    child: const Text('Lookup'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDeniedView(FThemeData theme) {
    return Container(
      color: theme.colors.muted,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FLucideIcons.videoOff,
              size: 36,
              color: theme.colors.destructive,
            ),
            const SizedBox(height: 8),
            Text(
              'Camera unavailable or permission denied',
              style: theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Use the manual Medical Record ID lookup below.',
              style: theme.typography.body.xs.copyWith(
                color: theme.colors.mutedForeground,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
