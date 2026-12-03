import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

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
    final theme = Theme.of(context);
    final isPlatformCameraSupported =
        ScannerInputBoundary.isCameraSupportedOnPlatform;

    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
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
                    color: theme.colorScheme.primaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.qr_code_scanner_rounded,
                    color: theme.colorScheme.onPrimaryContainer,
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
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        isPlatformCameraSupported
                            ? 'Scan KMS card barcode/QR or enter Medical Record ID'
                            : 'Manual lookup & handheld scanner mode (Desktop)',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isPlatformCameraSupported)
                  IconButton(
                    key: const Key('scanner_camera_toggle_button'),
                    icon: Icon(
                      _cameraActive
                          ? Icons.videocam_rounded
                          : Icons.videocam_off_rounded,
                    ),
                    tooltip: _cameraActive
                        ? 'Turn camera off'
                        : 'Turn camera on',
                    onPressed: _toggleCamera,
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
                              color: theme.colorScheme.primary.withValues(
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
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                color: Colors.greenAccent,
                                size: 8,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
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
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('scanner_manual_input_field'),
                    controller: _textController,
                    focusNode: _focusNode,
                    autofocus: widget.autofocusInput,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      hintText: 'IMN-YYYY-NNNN',
                      prefixIcon: const Icon(Icons.badge_outlined),
                      suffixIcon: _textController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded, size: 18),
                              onPressed: () {
                                _textController.clear();
                                setState(() {});
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _submitManual(),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    key: const Key('scanner_manual_submit_button'),
                    onPressed: _textController.text.trim().isEmpty
                        ? null
                        : _submitManual,
                    icon: const Icon(Icons.search_rounded),
                    label: const Text('Lookup'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionDeniedView(ThemeData theme) {
    return Container(
      color: theme.colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.all(16),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_rounded,
              size: 36,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 8),
            Text(
              'Camera unavailable or permission denied',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Use the manual Medical Record ID lookup below.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
