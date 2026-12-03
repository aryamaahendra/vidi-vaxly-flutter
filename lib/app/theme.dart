import 'package:flutter/services.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/theme/app_appearance.dart';
import '../core/theme/app_visual_tokens.dart';
import '../core/theme/raised_nav_theme.dart';

export '../core/theme/app_appearance.dart';
export '../core/theme/app_visual_tokens.dart';
export '../core/theme/raised_nav_theme.dart';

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
      onUpToDate: tokens.onPrimary,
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
      onCommitted: tokens.onPrimary,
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

  static ThemeData get lightTheme => build(ColorThemeId.sage);

  static ThemeData get darkTheme => build(ColorThemeId.obsidian);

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
      destructiveForeground: tokens.onPrimary,
      error: tokens.crimson,
      errorForeground: tokens.onPrimary,
      card: tokens.surface,
      border: tokens.borderColor,
    );

    final bodyFontFamily =
        GoogleFonts.plusJakartaSans().fontFamily ?? FTypeface.defaultFontFamily;
    final displayFontFamily =
        GoogleFonts.bricolageGrotesque().fontFamily ??
        FTypeface.defaultFontFamily;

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

    return FThemeData(
      touch: true,
      debugLabel: 'Vidi-Vaxly ${colorTheme.name} Touch',
      colors: colors,
      typography: typography,
      extensions: [tokens, statusColors],
    );
  }

  /// Monospace tabular text style (`IBM Plex Mono`) for metrics, MRNs, and codes.
  static TextStyle monoTextStyle(
    BuildContext context, {
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return GoogleFonts.ibmPlexMono(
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
    return GoogleFonts.bricolageGrotesque(
      fontSize: fontSize,
      fontWeight: fontWeight ?? FontWeight.w700,
      color: color ?? tokens.ink,
      letterSpacing: letterSpacing ?? -0.2,
      height: height,
    );
  }

  /// Builds a complete Material 3 [ThemeData] for [colorTheme].
  static ThemeData build(ColorThemeId colorTheme) {
    final tokens = AppVisualTokens.resolve(colorTheme);
    final statusColors = ClinicalStatusColors.fromTokens(tokens);

    final colorScheme = ColorScheme(
      brightness: tokens.brightness,
      primary: tokens.accent,
      onPrimary: tokens.onAccent,
      primaryContainer: tokens.primarySoft,
      onPrimaryContainer: tokens.primarySoftText,
      secondary: tokens.skyText,
      onSecondary: tokens.onPrimary,
      secondaryContainer: tokens.skySoft,
      onSecondaryContainer: tokens.skyText,
      tertiary: tokens.warnBar,
      onTertiary: tokens.onOchre,
      tertiaryContainer: tokens.ochreSoft,
      onTertiaryContainer: tokens.warnText,
      error: tokens.crimson,
      onError: tokens.onPrimary,
      errorContainer: tokens.coralSoft,
      onErrorContainer: tokens.crimson,
      surface: tokens.surface,
      onSurface: tokens.ink,
      onSurfaceVariant: tokens.inkMuted,
      surfaceContainerLowest: tokens.inputBg,
      surfaceContainerLow: tokens.paper,
      surfaceContainer: tokens.paperAlt,
      surfaceContainerHigh: tokens.paperAlt,
      surfaceContainerHighest: tokens.paperAlt,
      outline: tokens.borderStrong,
      outlineVariant: tokens.divider,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: tokens.ink,
      onInverseSurface: tokens.onInk,
      inversePrimary: tokens.primarySoft,
    );

    final raisedNavColors = tokens.isDark
        ? RaisedNavColors.dark
        : RaisedNavColors.light;

    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: tokens.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.paper,
      dividerColor: tokens.divider,
      extensions: [tokens, statusColors, raisedNavColors],
    );

    final jakarta = GoogleFonts.plusJakartaSansTextTheme();

    TextStyle displayStyle(TextStyle? base, FontWeight weight) {
      final merged = base ?? const TextStyle();
      return GoogleFonts.bricolageGrotesque(
        textStyle: merged,
        fontWeight: weight,
      );
    }

    final textTheme = TextTheme(
      displayLarge: displayStyle(jakarta.displayLarge, FontWeight.w700),
      displayMedium: displayStyle(jakarta.displayMedium, FontWeight.w700),
      displaySmall: displayStyle(jakarta.displaySmall, FontWeight.w700),
      headlineLarge: displayStyle(jakarta.headlineLarge, FontWeight.w700),
      headlineMedium: displayStyle(jakarta.headlineMedium, FontWeight.w700),
      headlineSmall: displayStyle(jakarta.headlineSmall, FontWeight.w700),
      titleLarge: displayStyle(jakarta.titleLarge, FontWeight.w700),
      titleMedium: displayStyle(jakarta.titleMedium, FontWeight.w600),
      titleSmall: jakarta.titleSmall,
      bodyLarge: jakarta.bodyLarge,
      bodyMedium: jakarta.bodyMedium,
      bodySmall: jakarta.bodySmall,
      labelLarge: jakarta.labelLarge,
      labelMedium: jakarta.labelMedium,
      labelSmall: jakarta.labelSmall,
    ).apply(bodyColor: tokens.ink, displayColor: tokens.ink);

    return baseTheme.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: tokens.surface,
        foregroundColor: tokens.ink,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: displayStyle(
          const TextStyle(fontSize: 18, letterSpacing: -0.2),
          FontWeight.w700,
        ).copyWith(color: tokens.ink),
        shape: Border(
          bottom: BorderSide(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        hintStyle: TextStyle(color: tokens.inkMuted.withValues(alpha: 0.65)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          borderSide: BorderSide(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          borderSide: BorderSide(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          borderSide: BorderSide(color: tokens.tealDeep, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          borderSide: BorderSide(
            color: tokens.crimson,
            width: tokens.borderWidth,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          borderSide: BorderSide(color: tokens.crimson, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.onAccent,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          side: BorderSide(
            color: tokens.borderStrong,
            width: tokens.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.buttonRadius),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.onAccent,
          minimumSize: const Size(48, 48),
          elevation: 0,
          side: BorderSide(
            color: tokens.borderStrong,
            width: tokens.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.buttonRadius),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.ink,
          backgroundColor: tokens.surface,
          minimumSize: const Size(48, 48),
          side: BorderSide(
            color: tokens.borderStrong,
            width: tokens.borderWidth,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.buttonRadius),
          ),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.tealDeep,
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.inputBg,
        selectedColor: tokens.primarySoft,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tokens.ink,
        ),
        side: BorderSide(color: tokens.borderColor, width: tokens.borderWidth),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        indicatorColor: tokens.accent,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
          side: BorderSide(color: tokens.borderStrong, width: 1.25),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return GoogleFonts.plusJakartaSans(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? tokens.ink : tokens.inkMuted,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 20,
            color: selected ? tokens.onAccent : tokens.inkMuted,
          );
        }),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accent,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.badgeRadius),
          side: BorderSide(color: tokens.borderStrong, width: 1.25),
        ),
        selectedIconTheme: IconThemeData(color: tokens.onAccent),
        unselectedIconTheme: IconThemeData(color: tokens.inkMuted),
        selectedLabelTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: tokens.ink,
        ),
        unselectedLabelTextStyle: GoogleFonts.plusJakartaSans(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: tokens.inkMuted,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.modalRadius),
          side: BorderSide(
            color: tokens.borderStrong,
            width: tokens.borderWidth,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.modalRadius),
          ),
          side: BorderSide(
            color: tokens.borderStrong,
            width: tokens.borderWidth,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: tokens.ink,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: tokens.onInk,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.borderStrong, width: 1.5),
        ),
      ),
    );
  }
}
