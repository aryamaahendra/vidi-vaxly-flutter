import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/theme/app_visual_tokens.dart';

/// Semantic severity tone for [AppAlertBanner].
enum AppAlertTone { warning, danger }

/// Inline clinical alert banner styled with Forui theme tokens and Remix icons.
class AppAlertBanner extends StatelessWidget {
  const AppAlertBanner({
    super.key,
    required this.message,
    this.tone = AppAlertTone.warning,
    this.title,
    this.icon,
    this.action,
    this.liveRegion,
  });

  final String message;
  final AppAlertTone tone;
  final String? title;
  final IconData? icon;
  final Widget? action;

  /// When null, defaults to `true` for [AppAlertTone.danger] so new errors
  /// are announced automatically by screen readers.
  final bool? liveRegion;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;

    final isWarning = tone == AppAlertTone.warning;
    final bg = isWarning ? tokens.ochreSoft : tokens.coralSoft;
    final border = tokens.borderColor;
    final iconBg = isWarning ? tokens.warnIconBg : tokens.dangerIconBg;
    final fg = isWarning ? tokens.warnText : tokens.crimson;
    final effectiveIcon =
        icon ??
        (isWarning ? RemixIcons.alert_line : RemixIcons.error_warning_line);

    final isLive = liveRegion ?? !isWarning;

    return Semantics(
      liveRegion: isLive,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          border: Border.all(color: border, width: tokens.borderWidth),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(tokens.innerRadius),
                  border: Border.all(color: tokens.borderColor, width: 1.25),
                ),
                child: Icon(effectiveIcon, size: 18, color: fg),
              ),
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
                      style: typography.body.xs.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    message,
                    style: typography.body.xs2.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w500,
                      height: 1.45,
                    ),
                  ),
                  if (action != null) ...[const SizedBox(height: 8), action!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
