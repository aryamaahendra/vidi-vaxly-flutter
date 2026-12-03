import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// A primary Forui button that displays a loading spinner when busy.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
  });

  final String text;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return FButton(
      size: .lg,
      onPress: isLoading ? null : onPressed,
      suffix: isLoading ? null : const Icon(FLucideIcons.arrowRight),
      child: isLoading ? const FCircularProgress(size: .sm) : Text(text),
    );
  }
}
