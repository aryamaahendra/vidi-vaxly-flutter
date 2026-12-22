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

    final hasTitle = title != null && title!.isNotEmpty;
    final iconBadge = ExcludeSemantics(
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(tokens.innerRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Icon(effectiveIcon, size: 18, color: fg),
      ),
    );

    final messageWidget = Text(
      message,
      style: typography.body.xs2.copyWith(
        color: fg,
        fontWeight: hasTitle ? FontWeight.w500 : FontWeight.w600,
        height: 1.45,
      ),
    );

    final subtitleWidget = hasTitle
        ? (action != null
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [messageWidget, const SizedBox(height: 8), action!],
                )
              : messageWidget)
        : action;

    return FAlert(
      variant: isWarning ? .primary : .destructive,
      liveRegion: isLive,
      clipBehavior: Clip.antiAlias,
      style: .delta(
        padding: .value(const EdgeInsets.all(14)),
        iconStyle: .value(IconThemeData(color: fg, size: 34)),
        titleTextStyle: .value(
          typography.body.xs.copyWith(color: fg, fontWeight: FontWeight.w700),
        ),
        subtitleTextStyle: .value(
          typography.body.xs2.copyWith(
            color: fg,
            fontWeight: FontWeight.w500,
            height: 1.45,
          ),
        ),
        decoration: .value(
          BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: border, width: tokens.borderWidth),
          ),
        ),
      ),
      icon: iconBadge,
      title: hasTitle ? Text(title!) : messageWidget,
      subtitle: subtitleWidget,
    );
  }
}
