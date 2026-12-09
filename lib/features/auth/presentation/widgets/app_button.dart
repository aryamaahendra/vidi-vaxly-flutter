import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../core/theme/app_visual_tokens.dart';

/// A primary Forui button with a Classic + Plush border and loading spinner.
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
    final tokens = context.visualTokens;

    return FButton(
      size: .lg,
      style: .delta(
        decoration: .delta([
          .all(
            .value(
              BoxDecoration(
                color: tokens.primary,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
            ),
          ),
        ]),
      ),
      onPress: isLoading ? null : onPressed,
      child: isLoading ? const FCircularProgress(size: .sm) : Text(text),
    );
  }
}
