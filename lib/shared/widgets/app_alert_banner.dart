import 'package:flutter/material.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Semantic severity tone for [AppAlertBanner].
enum AppAlertTone { warning, danger }

/// Inline clinical alert banner adapting to Soft Care vs Classic tokens.
class AppAlertBanner extends StatelessWidget {
  const AppAlertBanner({
    super.key,
    required this.message,
    this.tone = AppAlertTone.warning,
    this.title,
    this.icon,
    this.action,
  });

  final String message;
  final AppAlertTone tone;
  final String? title;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final theme = Theme.of(context);

    final isWarning = tone == AppAlertTone.warning;
    final bg = isWarning ? tokens.ochreSoft : tokens.coralSoft;
    final border = tokens.isSoft
        ? (isWarning ? tokens.warnBorder : tokens.dangerBorder)
        : tokens.borderColor;
    final iconBg = isWarning ? tokens.warnIconBg : tokens.dangerIconBg;
    final fg = isWarning ? tokens.warnText : tokens.crimson;
    final effectiveIcon =
        icon ??
        (isWarning ? Icons.warning_amber_rounded : Icons.error_outline_rounded);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(
          tokens.isSoft ? 16 : tokens.cardRadius,
        ),
        border: Border.all(color: border, width: tokens.borderWidth),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(
                tokens.isSoft ? 10 : tokens.innerRadius,
              ),
              border: tokens.isSoft
                  ? null
                  : Border.all(color: tokens.borderColor, width: 1.25),
            ),
            child: Icon(effectiveIcon, size: 18, color: fg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (title != null && title!.isNotEmpty) ...[
                  Text(
                    title!,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  message,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
                if (action != null) ...[const SizedBox(height: 8), action!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
