import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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

  /// Default light clinical palette.
  static const light = ClinicalStatusColors(
    upToDate: Color(0xFF1B6B40),
    onUpToDate: Color(0xFFFFFFFF),
    upToDateContainer: Color(0xFFD7F4E1),
    onUpToDateContainer: Color(0xFF063A1D),
    overdue: Color(0xFFBA1A1A),
    onOverdue: Color(0xFFFFFFFF),
    overdueContainer: Color(0xFFFFDAD6),
    onOverdueContainer: Color(0xFF410002),
    dueSoon: Color(0xFF8C5000),
    onDueSoon: Color(0xFFFFFFFF),
    dueSoonContainer: Color(0xFFFFDCBE),
    onDueSoonContainer: Color(0xFF2C1600),
    draft: Color(0xFF4C616B),
    onDraft: Color(0xFFFFFFFF),
    draftContainer: Color(0xFFCFE6F1),
    onDraftContainer: Color(0xFF071E26),
    committed: Color(0xFF1D5A90),
    onCommitted: Color(0xFFFFFFFF),
    committedContainer: Color(0xFFD2E4FF),
    onCommittedContainer: Color(0xFF001C3B),
  );

  /// Default dark clinical palette.
  static const dark = ClinicalStatusColors(
    upToDate: Color(0xFF7ED89D),
    onUpToDate: Color(0xFF00391A),
    upToDateContainer: Color(0xFF005228),
    onUpToDateContainer: Color(0xFF99F5B7),
    overdue: Color(0xFFFFB4AB),
    onOverdue: Color(0xFF690005),
    overdueContainer: Color(0xFF93000A),
    onOverdueContainer: Color(0xFFFFDAD6),
    dueSoon: Color(0xFFFFB878),
    onDueSoon: Color(0xFF4A2800),
    dueSoonContainer: Color(0xFF6A3B00),
    onDueSoonContainer: Color(0xFFFFDCBE),
    draft: Color(0xFFB3CAD5),
    onDraft: Color(0xFF1E333C),
    draftContainer: Color(0xFF354A53),
    onDraftContainer: Color(0xFFCFE6F1),
    committed: Color(0xFFA0C9FF),
    onCommitted: Color(0xFF00325A),
    committedContainer: Color(0xFF00497E),
    onCommittedContainer: Color(0xFFD2E4FF),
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

/// Central theme definition for the application using clinical slate Material 3.
class AppTheme {
  AppTheme._();

  /// Primary clinical slate seed color.
  static const Color slateSeedColor = Color(0xFF2C5E7A);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: slateSeedColor,
      brightness: Brightness.light,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [ClinicalStatusColors.light],
    );

    return baseTheme.copyWith(
      textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: slateSeedColor,
      brightness: Brightness.dark,
    );

    final baseTheme = ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      extensions: const [ClinicalStatusColors.dark],
    );

    return baseTheme.copyWith(
      textTheme: GoogleFonts.interTextTheme(baseTheme.textTheme),
      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerLowest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorScheme.primary,
          foregroundColor: colorScheme.onPrimary,
          minimumSize: const Size.fromHeight(48),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
