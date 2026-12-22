import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_appearance.dart';
import '../core/theme/app_visual_tokens.dart';

export '../core/theme/app_appearance.dart';
export '../core/theme/app_visual_tokens.dart';

/// Semantic clinical status colors for badges, indicators, and alerts.
@immutable
class ClinicalStatusColors extends ThemeExtension<ClinicalStatusColors> {
  const ClinicalStatusColors({
    required this.upToDate,
    required this.onUpToDate,
    required this.upToDateContainer,
    required this.onUpToDateContainer,
    required this.overdue,
    required this.onOverdue,
    required this.overdueContainer,
    required this.onOverdueContainer,
    required this.dueSoon,
    required this.onDueSoon,
    required this.dueSoonContainer,
    required this.onDueSoonContainer,
    required this.draft,
    required this.onDraft,
    required this.draftContainer,
    required this.onDraftContainer,
    required this.committed,
    required this.onCommitted,
    required this.committedContainer,
    required this.onCommittedContainer,
  });

  final Color upToDate;
  final Color onUpToDate;
  final Color upToDateContainer;
  final Color onUpToDateContainer;

  final Color overdue;
  final Color onOverdue;
  final Color overdueContainer;
  final Color onOverdueContainer;

  final Color dueSoon;
  final Color onDueSoon;
  final Color dueSoonContainer;
  final Color onDueSoonContainer;

  final Color draft;
  final Color onDraft;
  final Color draftContainer;
  final Color onDraftContainer;

  final Color committed;
  final Color onCommitted;
  final Color committedContainer;
  final Color onCommittedContainer;

  /// Builds semantic clinical colors from the active [AppVisualTokens].
  factory ClinicalStatusColors.fromTokens(AppVisualTokens tokens) {
    return ClinicalStatusColors(
      upToDate: tokens.tealDeep,
      onUpToDate: tokens.isDark ? tokens.onPrimary : tokens.onInk,
      upToDateContainer: tokens.primarySoft,
      onUpToDateContainer: tokens.primarySoftText,
      overdue: tokens.crimson,
      onOverdue: tokens.onCoral,
      overdueContainer: tokens.coralSoft,
      onOverdueContainer: tokens.crimson,
      dueSoon: tokens.warnBar,
      onDueSoon: tokens.onOchre,
      dueSoonContainer: tokens.ochreSoft,
      onDueSoonContainer: tokens.warnText,
      draft: tokens.inkMuted,
      onDraft: tokens.onInk,
      draftContainer: tokens.paperAlt,
      onDraftContainer: tokens.ink,
      committed: tokens.skyText,
      onCommitted: tokens.isDark ? tokens.onPrimary : tokens.onInk,
      committedContainer: tokens.skySoft,
      onCommittedContainer: tokens.skyText,
    );
  }

  /// Default light clinical palette.
  static const light = ClinicalStatusColors(
    upToDate: Color(0xFF09685A),
    onUpToDate: Color(0xFFFFFFFF),
    upToDateContainer: Color(0xFFDFF5EE),
    onUpToDateContainer: Color(0xFF09685A),
    overdue: Color(0xFFB91C1C),
    onOverdue: Color(0xFFFFFFFF),
    overdueContainer: Color(0xFFFFEFED),
    onOverdueContainer: Color(0xFFB91C1C),
    dueSoon: Color(0xFFD97706),
    onDueSoon: Color(0xFF14171A),
    dueSoonContainer: Color(0xFFFEF6E4),
    onDueSoonContainer: Color(0xFF78350F),
    draft: Color(0xFF4B6360),
    onDraft: Color(0xFFFFFFFF),
    draftContainer: Color(0xFFE5EEEC),
    onDraftContainer: Color(0xFF122624),
    committed: Color(0xFF1D548A),
    onCommitted: Color(0xFFFFFFFF),
    committedContainer: Color(0xFFE2F0FF),
    onCommittedContainer: Color(0xFF1D548A),
  );

  /// Default dark clinical palette.
  static const dark = ClinicalStatusColors(
    upToDate: Color(0xFF9ED8B0),
    onUpToDate: Color(0xFF091E12),
    upToDateContainer: Color(0x267AC493),
    onUpToDateContainer: Color(0xFF9FDCB3),
    overdue: Color(0xFFFBA69F),
    onOverdue: Color(0xFF260908),
    overdueContainer: Color(0x24F38B82),
    onOverdueContainer: Color(0xFFFBA69F),
    dueSoon: Color(0xFFE6B84C),
    onDueSoon: Color(0xFF1C1504),
    dueSoonContainer: Color(0x24EFC45A),
    onDueSoonContainer: Color(0xFFF7D97E),
    draft: Color(0xFF98AB9D),
    onDraft: Color(0xFF0C140F),
    draftContainer: Color(0xFF162019),
    onDraftContainer: Color(0xFFEBF2EC),
    committed: Color(0xFF93D5FA),
    onCommitted: Color(0xFF091E12),
    committedContainer: Color(0x266EBDEB),
    onCommittedContainer: Color(0xFF93D5FA),
  );

  @override
  ClinicalStatusColors copyWith({
    Color? upToDate,
    Color? onUpToDate,
    Color? upToDateContainer,
    Color? onUpToDateContainer,
    Color? overdue,
    Color? onOverdue,
    Color? overdueContainer,
    Color? onOverdueContainer,
    Color? dueSoon,
    Color? onDueSoon,
    Color? dueSoonContainer,
    Color? onDueSoonContainer,
    Color? draft,
    Color? onDraft,
    Color? draftContainer,
    Color? onDraftContainer,
    Color? committed,
    Color? onCommitted,
    Color? committedContainer,
    Color? onCommittedContainer,
  }) {
    return ClinicalStatusColors(
      upToDate: upToDate ?? this.upToDate,
      onUpToDate: onUpToDate ?? this.onUpToDate,
      upToDateContainer: upToDateContainer ?? this.upToDateContainer,
      onUpToDateContainer: onUpToDateContainer ?? this.onUpToDateContainer,
      overdue: overdue ?? this.overdue,
      onOverdue: onOverdue ?? this.onOverdue,
      overdueContainer: overdueContainer ?? this.overdueContainer,
      onOverdueContainer: onOverdueContainer ?? this.onOverdueContainer,
      dueSoon: dueSoon ?? this.dueSoon,
      onDueSoon: onDueSoon ?? this.onDueSoon,
      dueSoonContainer: dueSoonContainer ?? this.dueSoonContainer,
      onDueSoonContainer: onDueSoonContainer ?? this.onDueSoonContainer,
      draft: draft ?? this.draft,
      onDraft: onDraft ?? this.onDraft,
      draftContainer: draftContainer ?? this.draftContainer,
      onDraftContainer: onDraftContainer ?? this.onDraftContainer,
      committed: committed ?? this.committed,
      onCommitted: onCommitted ?? this.onCommitted,
      committedContainer: committedContainer ?? this.committedContainer,
      onCommittedContainer: onCommittedContainer ?? this.onCommittedContainer,
    );
  }

  @override
  ClinicalStatusColors lerp(
    ThemeExtension<ClinicalStatusColors>? other,
    double t,
  ) {
    if (other is! ClinicalStatusColors) {
      return this;
    }
    return ClinicalStatusColors(
      upToDate: Color.lerp(upToDate, other.upToDate, t) ?? upToDate,
      onUpToDate: Color.lerp(onUpToDate, other.onUpToDate, t) ?? onUpToDate,
      upToDateContainer:
          Color.lerp(upToDateContainer, other.upToDateContainer, t) ??
          upToDateContainer,
      onUpToDateContainer:
          Color.lerp(onUpToDateContainer, other.onUpToDateContainer, t) ??
          onUpToDateContainer,
      overdue: Color.lerp(overdue, other.overdue, t) ?? overdue,
      onOverdue: Color.lerp(onOverdue, other.onOverdue, t) ?? onOverdue,
      overdueContainer:
          Color.lerp(overdueContainer, other.overdueContainer, t) ??
          overdueContainer,
      onOverdueContainer:
          Color.lerp(onOverdueContainer, other.onOverdueContainer, t) ??
          onOverdueContainer,
      dueSoon: Color.lerp(dueSoon, other.dueSoon, t) ?? dueSoon,
      onDueSoon: Color.lerp(onDueSoon, other.onDueSoon, t) ?? onDueSoon,
      dueSoonContainer:
          Color.lerp(dueSoonContainer, other.dueSoonContainer, t) ??
          dueSoonContainer,
      onDueSoonContainer:
          Color.lerp(onDueSoonContainer, other.onDueSoonContainer, t) ??
          onDueSoonContainer,
      draft: Color.lerp(draft, other.draft, t) ?? draft,
      onDraft: Color.lerp(onDraft, other.onDraft, t) ?? onDraft,
      draftContainer:
          Color.lerp(draftContainer, other.draftContainer, t) ?? draftContainer,
      onDraftContainer:
          Color.lerp(onDraftContainer, other.onDraftContainer, t) ??
          onDraftContainer,
      committed: Color.lerp(committed, other.committed, t) ?? committed,
      onCommitted: Color.lerp(onCommitted, other.onCommitted, t) ?? onCommitted,
      committedContainer:
          Color.lerp(committedContainer, other.committedContainer, t) ??
          committedContainer,
      onCommittedContainer:
          Color.lerp(onCommittedContainer, other.onCommittedContainer, t) ??
          onCommittedContainer,
    );
  }
}

/// Central theme builder for Classic UI Style (Plush radius) with Sage Botanical (light) and Obsidian Violet (dark).
class AppTheme {
  AppTheme._();

  /// Builds a touch-first Forui [FThemeData] for [colorTheme] with Google Fonts
  /// typography and [AppVisualTokens] + [ClinicalStatusColors] extensions.
  static FThemeData buildForui(ColorThemeId colorTheme) {
    final tokens = AppVisualTokens.resolve(colorTheme);
    final statusColors = ClinicalStatusColors.fromTokens(tokens);

    final colors = FColors(
      brightness: tokens.brightness,
      systemOverlayStyle: tokens.isDark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      barrier: tokens.isDark
          ? const Color(0x7A000000)
          : const Color(0x33000000),
      background: tokens.paper,
      foreground: tokens.ink,
      primary: tokens.primary,
      primaryForeground: tokens.onPrimary,
      secondary: tokens.paperAlt,
      secondaryForeground: tokens.ink,
      muted: tokens.paperAlt,
      mutedForeground: tokens.inkMuted,
      destructive: tokens.crimson,
      destructiveForeground: tokens.isDark ? tokens.onCoral : tokens.onInk,
      error: tokens.crimson,
      errorForeground: tokens.isDark ? tokens.onCoral : tokens.onInk,
      card: tokens.surface,
      border: tokens.borderColor,
    );

    // Bundled in pubspec.yaml (assets/fonts/) so offline-first builds never fetch fonts over HTTP.
    const bodyFontFamily = 'PlusJakartaSans';
    const displayFontFamily = 'BricolageGrotesque';

    final typography = FTypography(
      display: FTypeface.inherit(
        colors: colors,
        touch: true,
        fontFamily: displayFontFamily,
      ),
      body: FTypeface.inherit(
        colors: colors,
        touch: true,
        fontFamily: bodyFontFamily,
      ),
    );

    // Classic + Plush geometry: 1.5px borders, zero drop shadows, plush radii,
    // and teal-deep focus rings.
    final style = FStyle(
      formFieldStyle: .inherit(
        colors: colors,
        typography: typography,
        touch: true,
      ),
      focusedOutlineStyle: FFocusedOutlineStyle(
        color: tokens.tealDeep,
        borderRadius: BorderRadius.circular(tokens.inputRadius),
      ),
      iconStyle: IconThemeData(
        color: colors.foreground,
        size: typography.body.lg.fontSize,
      ),
      sizes: FSizes.inherit(touch: true),
      tappableStyle: FTappableStyle(),
      borderRadius: FBorderRadius(
        sm: BorderRadius.all(Radius.circular(tokens.badgeRadius)),
        md: BorderRadius.all(Radius.circular(tokens.innerRadius)),
        lg: BorderRadius.all(Radius.circular(tokens.inputRadius)),
        xl: BorderRadius.all(Radius.circular(tokens.buttonRadius)),
        xl2: BorderRadius.all(Radius.circular(tokens.cardRadius)),
        xl3: BorderRadius.all(Radius.circular(tokens.modalRadius)),
      ),
      borderWidth: tokens.borderWidth,
      shadow: const [],
    );

    final buttonStyles = _buildButtonStyles(
      colors: colors,
      typography: typography,
      style: style,
      tokens: tokens,
    );

    final lineCalendarStyle = _buildLineCalendarStyle(
      colors: colors,
      typography: typography,
      style: style,
      tokens: tokens,
    );

    return FThemeData(
      touch: true,
      debugLabel: 'AlDol ${colorTheme.name} Touch',
      colors: colors,
      typography: typography,
      style: style,
      buttonStyles: buttonStyles,
      lineCalendarStyle: lineCalendarStyle,
      extensions: [tokens, statusColors],
    );
  }

  /// Classic + Plush button styles: every button uses `buttonRadius` (`xl`)
  /// for standard sizes (sm/md/lg), and `primary` carries the same 1.5px border
  /// as `outline` so primary CTAs share one consistent shape, color, and size.
  static FButtonStyles _buildButtonStyles({
    required FColors colors,
    required FTypography typography,
    required FStyle style,
    required AppVisualTokens tokens,
  }) {
    final buttonStyle = style.copyWith(
      borderRadius: FBorderRadius(
        sm: style.borderRadius.sm,
        md: style.borderRadius.xl,
        lg: style.borderRadius.lg,
        xl: style.borderRadius.xl,
        xl2: style.borderRadius.xl2,
        xl3: style.borderRadius.xl3,
      ),
      focusedOutlineStyle: FFocusedOutlineStyle(
        color: tokens.tealDeep,
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
      ),
    );
    final base = FButtonStyles.inherit(
      colors: colors,
      typography: typography,
      style: buttonStyle,
      touch: true,
    );
    FButtonSizeStyles borderedSolid(
      Color background,
      Color foreground,
    ) => FButtonSizeStyles.inherit(
      typography: typography,
      style: buttonStyle,
      touch: true,
      decoration: (radius) => .from(
        ShapeDecoration(
          shape: RoundedSuperellipseBorder(
            side: BorderSide(color: colors.border, width: style.borderWidth),
            borderRadius: radius,
          ),
          color: background,
        ),
        variants: {
          [.hovered, .pressed]: .shapeDelta(color: colors.hover(background)),
          [.disabled]: .shapeDelta(color: colors.disable(background)),
          [.selected]: .shapeDelta(color: colors.hover(background)),
          [.selected.and(.disabled)]: .shapeDelta(
            color: colors.disable(colors.hover(background)),
          ),
        },
      ),
      foregroundColor: foreground,
      disabledForegroundColor: colors.disable(foreground),
    );

    final borderedPrimary = borderedSolid(
      colors.primary,
      colors.primaryForeground,
    );
    final borderedDestructive = borderedSolid(tokens.coralSoft, tokens.crimson);

    return FButtonStyles(
      FVariants(
        borderedPrimary,
        variants: {
          [.primary]: borderedPrimary,
          [.secondary]: base.secondary,
          [.destructive]: borderedDestructive,
          [.outline]: base.outline,
          [.ghost]: base.ghost,
        },
      ),
    );
  }

  /// Classic + Plush line calendar style: 1.5px borders, `inputRadius` tiles,
  /// tabular mono day numbers, and high-contrast selected / today states.
  static FLineCalendarStyle _buildLineCalendarStyle({
    required FColors colors,
    required FTypography typography,
    required FStyle style,
    required AppVisualTokens tokens,
  }) {
    final radius = BorderRadius.circular(tokens.inputRadius);
    final baseBorder = RoundedSuperellipseBorder(
      side: BorderSide(color: colors.border, width: style.borderWidth),
      borderRadius: radius,
    );
    final focusedShape = RoundedSuperellipseBorder(
      side: BorderSide(color: tokens.tealDeep, width: style.borderWidth),
      borderRadius: radius,
    );
    final todayShape = RoundedSuperellipseBorder(
      side: BorderSide(color: tokens.tealDeep, width: style.borderWidth),
      borderRadius: radius,
    );

    return FLineCalendarStyle(
      decoration: FVariants.from(
        ShapeDecoration(shape: baseBorder, color: colors.card),
        variants: {
          [.focused]: .shapeDelta(shape: focusedShape),
          [.hovered, .pressed]: .shapeDelta(color: colors.secondary),
          [.hovered.and(.focused), .pressed.and(.focused)]: .shapeDelta(
            color: colors.secondary,
            shape: focusedShape,
          ),
          [.disabled]: .shapeDelta(color: colors.disable(colors.card)),
          [.disabled.and(.focused)]: .shapeDelta(
            color: colors.disable(colors.card),
            shape: focusedShape,
          ),
          [.today]: .shapeDelta(color: tokens.paperAlt, shape: todayShape),
          [.today.and(.hovered), .today.and(.pressed)]: .shapeDelta(
            color: colors.hover(tokens.paperAlt),
            shape: todayShape,
          ),
          [.today.and(.focused)]: .shapeDelta(
            color: tokens.paperAlt,
            shape: focusedShape,
          ),
          [.selected]: .shapeDelta(color: colors.primary, shape: baseBorder),
          [.selected.and(.focused)]: .shapeDelta(
            color: colors.primary,
            shape: focusedShape,
          ),
          [.selected.and(.hovered), .selected.and(.pressed)]: .shapeDelta(
            color: colors.hover(colors.primary),
            shape: baseBorder,
          ),
          [.selected.and(.disabled)]: .shapeDelta(
            color: colors.disable(colors.primary),
          ),
        },
      ),
      todayIndicatorColor: FVariants(
        tokens.tealDeep,
        variants: {
          [.hovered, .pressed]: colors.hover(tokens.tealDeep),
          [.disabled]: colors.disable(tokens.tealDeep),
          [.selected]: colors.primaryForeground,
          [.selected.and(.hovered), .selected.and(.pressed)]: colors.hover(
            colors.primaryForeground,
          ),
          [.selected.and(.disabled)]: colors.disable(colors.primaryForeground),
        },
      ),
      dateTextStyle: FVariants.from(
        TextStyle(
          fontFamily: 'IBMPlexMono',
          fontSize: typography.body.sm.fontSize,
          fontWeight: FontWeight.w600,
          color: colors.foreground,
          height: 1,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        variants: {
          [.disabled]: .delta(color: colors.disable(colors.foreground)),
          [.selected]: .delta(color: colors.primaryForeground),
          [.selected.and(.disabled)]: .delta(
            color: colors.disable(colors.primaryForeground),
          ),
        },
      ),
      weekdayTextStyle: FVariants.from(
        typography.body.xs3.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.w500,
          height: 1,
        ),
        variants: {
          [.disabled]: .delta(color: colors.disable(colors.mutedForeground)),
          [.selected]: .delta(color: colors.primaryForeground),
          [.selected.and(.disabled)]: .delta(
            color: colors.disable(colors.primaryForeground),
          ),
        },
      ),
      tappableStyle: style.tappableStyle,
      itemSpacing: 8,
      contentEdgeSpacing: 12,
      contentSpacing: 4,
    );
  }

  /// Monospace tabular text style (`IBM Plex Mono`) for metrics, MRNs, and codes.
  static TextStyle monoTextStyle(
    BuildContext context, {
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: 'IBMPlexMono',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Display heading text style (`Bricolage Grotesque`).
  static TextStyle displayTextStyle(
    BuildContext context, {
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
    double? letterSpacing,
    double? height,
  }) {
    final tokens = context.visualTokens;
    return TextStyle(
      fontFamily: 'BricolageGrotesque',
      fontSize: fontSize,
      fontWeight: fontWeight ?? FontWeight.w700,
      color: color ?? tokens.ink,
      letterSpacing: letterSpacing ?? -0.2,
      height: height,
    );
  }
}
