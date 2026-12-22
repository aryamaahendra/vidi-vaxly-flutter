import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/utils/clinical_formatters.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/clinical_triage.dart';
import '../../../../shared/models/immunization_status.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/status_badge.dart';

/// Clinical triage summary card matching `TriageSummaryCard` in `ScannerPage.tsx`.
class TriageSummaryCard extends ConsumerWidget {
  const TriageSummaryCard({super.key, required this.triage, this.onReset});

  final ClinicalTriage triage;
  final VoidCallback? onReset;

  String _formatDoseLabel(DoseStatusResult dose) {
    return '${dose.vaccineName} #${dose.doseNumber}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final tokens = context.visualTokens;
    final clinicalColors = context.clinicalColors;
    final session = ref.watch(sessionProvider);

    final canRecordVisit = switch (session) {
      SessionAuthenticated(:final user) =>
        user.role == UserRole.admin || user.facilities.isNotEmpty,
      _ => false,
    };

    final status = triage.immunizationStatus;
    final isOverdue = status.childOverallStatus == ChildOverallStatus.overdue;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header
          _buildHeader(context, theme, tokens, clinicalColors, isOverdue),

          // Conditional Red Alert: Contraindications
          if (triage.contraindications != null &&
              triage.contraindications!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAlertBox(
              context,
              backgroundColor: tokens.coralSoft,
              titleColor: tokens.crimson,
              title: context.l10n.childDetailContraindications,
              body: triage.contraindications!,
              isAlert: true,
            ),
          ],

          // Conditional Amber Alert: Disability / Special Care
          if (triage.disability != null &&
              triage.disability!.trim().isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildAlertBox(
              context,
              backgroundColor: tokens.ochreSoft,
              titleColor: tokens.warnText,
              title: context.l10n.scanDisabilitySpecialCare,
              body: triage.disability!,
            ),
          ],

          // Immunization Summary
          const SizedBox(height: 16),
          _buildImmunizationSummary(context, theme, tokens, clinicalColors),

          // Latest Growth Measurement
          if (triage.latestGrowthMeasurement != null) ...[
            const SizedBox(height: 16),
            _buildGrowthSummary(
              context,
              theme,
              tokens,
              triage.latestGrowthMeasurement!,
            ),
          ],

          // Linked Guardians
          if (triage.guardians.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildGuardiansSection(context, theme, tokens),
          ],

          // Recent Visits
          if (triage.recentVisits.isNotEmpty) ...[
            const SizedBox(height: 16),
            _buildRecentVisitsSection(context, theme, tokens),
          ],

          // 0-Facility Guard Notice
          if (!canRecordVisit) ...[
            const SizedBox(height: 16),
            _buildZeroFacilityNotice(context, theme, tokens),
          ],

          // Actions
          const SizedBox(height: 20),
          _buildActions(context, theme, tokens, canRecordVisit),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    ClinicalStatusColors clinicalColors,
    bool isOverdue,
  ) {
    final status = triage.immunizationStatus;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                triage.medicalRecordId.isEmpty
                    ? context.l10n.childCardProvisionalSync
                    : triage.medicalRecordId,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.inkMuted,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                triage.name,
                style: AppTheme.displayTextStyle(context, fontSize: 18),
              ),
              const SizedBox(height: 2),
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    formatChildAge(triage.dateOfBirth, l10n: context.l10n),
                    style: theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  Text(
                    '·',
                    style: theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  Text(
                    triage.sex.localizedLabel(context.l10n),
                    style: theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  if (triage.bloodType != null) ...[
                    Text(
                      '·',
                      style: theme.typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                    Text(
                      context.l10n.scanBloodType(triage.bloodType!.toWire()),
                      style: theme.typography.body.xs.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                  ],
                  Text(
                    '·',
                    style: theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                  Text(
                    triage.wilayah.name,
                    style: theme.typography.body.xs.copyWith(
                      color: tokens.inkMuted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        if (status.childOverallStatus case final overallStatus?)
          Text(
            overallStatus.localizedLabel(context.l10n),
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w700,
              color: isOverdue
                  ? clinicalColors.overdue
                  : clinicalColors.upToDate,
            ),
          )
        else
          StatusBadge(
            key: const Key('triage_offline_status_badge'),
            label: context.l10n.scanStatusOffline,
            type: StatusBadgeType.notYetDue,
            compact: true,
          ),
      ],
    );
  }

  Widget _buildAlertBox(
    BuildContext context, {
    required Color backgroundColor,
    required Color titleColor,
    required String title,
    required String body,
    bool isAlert = false,
  }) {
    final theme = context.theme;
    final tokens = context.visualTokens;

    return Semantics(
      liveRegion: isAlert,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          border: Border.all(
            color: tokens.borderColor,
            width: tokens.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w700,
                color: titleColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              body,
              style: theme.typography.body.xs.copyWith(color: tokens.ink),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImmunizationSummary(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    ClinicalStatusColors clinicalColors,
  ) {
    final status = triage.immunizationStatus;
    final totalFromVaccines = status.vaccines.fold<int>(
      0,
      (sum, v) => sum + v.totalDoses,
    );
    final series = status.seriesCompletion;

    // Pair matching units only: never divide dosesCompleted by totalSeries,
    // and omit denominator/percentage when total is unknown.
    final String progressLabel;
    if (totalFromVaccines > 0) {
      final pct = ((status.dosesCompleted / totalFromVaccines) * 100)
          .round()
          .clamp(0, 100);
      progressLabel = context.l10n.scanDosesProgress(
        status.dosesCompleted,
        totalFromVaccines,
        pct,
      );
    } else if (series != null && series.totalSeries > 0) {
      final pct = ((series.completedSeries / series.totalSeries) * 100)
          .round()
          .clamp(0, 100);
      progressLabel = context.l10n.scanSeriesProgress(
        series.completedSeries,
        series.totalSeries,
        pct,
      );
    } else {
      progressLabel = context.l10n.scanDosesRecorded(status.dosesCompleted);
    }

    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                context.l10n.scanImmunizationSeries,
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              Text(
                progressLabel,
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: theme.typography.body.xs.fontSize,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
          if (status.overdueDoses.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${context.l10n.immunizationOverduePrefix}${status.overdueDoses.map(_formatDoseLabel).join(', ')}',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: clinicalColors.overdue,
              ),
            ),
          ],
          if (status.dosesDueToday.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${context.l10n.scanDueTodayPrefix}${status.dosesDueToday.map(_formatDoseLabel).join(', ')}',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
          ],
          if (status.nextDueDoses.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              '${context.l10n.immunizationNextDuePrefix}${status.nextDueDoses.map(_formatDoseLabel).join(', ')}',
              style: theme.typography.body.xs.copyWith(color: tokens.inkMuted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildGrowthSummary(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    TriageGrowthMeasurement growth,
  ) {
    final valueStyle = AppTheme.monoTextStyle(
      context,
      fontSize: 12,
      color: tokens.ink,
    );

    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(
                context.l10n.scanLatestGrowth,
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              Text(
                formatUtcDate(growth.visitDate, l10n: context.l10n),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: theme.typography.body.xs.fontSize,
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 2,
            children: [
              Text(
                '${growth.weightKg.toStringAsFixed(1)} kg',
                style: valueStyle,
              ),
              Text('·', style: valueStyle),
              Text(
                '${growth.heightCm.toStringAsFixed(1)} cm',
                style: valueStyle,
              ),
              if (growth.headCircumferenceCm != null) ...[
                Text('·', style: valueStyle),
                Text(
                  context.l10n.scanHeadCircShort(
                    growth.headCircumferenceCm!.toStringAsFixed(1),
                  ),
                  style: valueStyle,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGuardiansSection(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
  ) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.guardiansSectionTitle,
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < triage.guardians.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildGuardianRow(context, theme, tokens, triage.guardians[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildGuardianRow(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    TriageGuardian guardian,
  ) {
    final phone = guardian.phone?.trim();
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        Text(
          '${guardian.name} (${localizeGuardianRelationship(guardian.relationship, context.l10n)})',
          style: theme.typography.body.xs.copyWith(
            color: tokens.ink,
            height: 1.4,
          ),
        ),
        if (phone != null && phone.isNotEmpty)
          Semantics(
            label: context.l10n.overdueCardCopyPhoneSemantics(phone),
            button: true,
            child: FTappable(
              onPress: () async {
                try {
                  await Clipboard.setData(ClipboardData(text: phone));
                  if (!context.mounted) return;
                  showFToast(
                    context: context,
                    title: LocalizedText(
                      (l10n) => l10n.overdueCardCopiedPhone(phone),
                    ),
                    duration: const Duration(seconds: 2),
                  );
                } catch (_) {
                  if (!context.mounted) return;
                  showFToast(
                    context: context,
                    title: LocalizedText((l10n) => l10n.scanPhoneCopyFailed),
                    icon: const Icon(RemixIcons.error_warning_line, size: 16),
                    duration: const Duration(seconds: 3),
                  );
                }
              },
              builder: (_, _, child) => child!,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        phone,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: theme.typography.body.xs.fontSize,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(width: 6),
                      ExcludeSemantics(
                        child: Icon(
                          RemixIcons.file_copy_line,
                          size: 16,
                          color: tokens.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildRecentVisitsSection(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
  ) {
    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.scanRecentVisits,
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < triage.recentVisits.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildVisitRow(context, theme, tokens, triage.recentVisits[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildVisitRow(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    TriageRecentVisit visit,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: formatUtcDate(visit.visitDate, l10n: context.l10n),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.ink,
                ),
              ),
              TextSpan(
                text: ' · ${visit.facilityName}',
                style: theme.typography.body.xs.copyWith(
                  color: tokens.inkMuted,
                ),
              ),
            ],
          ),
        ),
        if (visit.administeredVaccines.isNotEmpty)
          Text(
            visit.administeredVaccines.join(', '),
            style: theme.typography.body.xs2.copyWith(
              fontSize: 11,
              color: tokens.tealDeep,
            ),
          ),
      ],
    );
  }

  Widget _buildZeroFacilityNotice(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
  ) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tokens.ochreSoft,
          borderRadius: BorderRadius.circular(tokens.inputRadius),
          border: Border.all(color: tokens.borderColor, width: 1),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                RemixIcons.alert_line,
                size: 16,
                color: tokens.warnText,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.scanZeroFacilityNotice,
                style: theme.typography.body.xs.copyWith(
                  color: tokens.warnText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActions(
    BuildContext context,
    FThemeData theme,
    AppVisualTokens tokens,
    bool canRecordVisit,
  ) {
    final textScale = MediaQuery.textScalerOf(context).scale(14);
    final recordVisitButton = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FButton(
        key: const Key('triage_record_visit_button'),
        style: .delta(
          decoration: .delta([
            .all(
              .value(
                BoxDecoration(
                  color: theme.colors.primary,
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
        onPress: canRecordVisit
            ? () => context.push('/children/${triage.id}/visits/new')
            : null,
        prefix: Icon(
          RemixIcons.stethoscope_line,
          size: 16,
          color: tokens.onPrimary,
        ),
        child: Flexible(
          child: Text(
            context.l10n.overdueCardRecordVisit,
            textAlign: TextAlign.center,
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w700,
              color: tokens.onPrimary,
            ),
          ),
        ),
      ),
    );

    final openRecordButton = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: FButton(
        key: const Key('triage_open_record_button'),
        variant: .outline,
        onPress: () => context.push('/children/${triage.id}'),
        suffix: Icon(
          RemixIcons.arrow_right_s_line,
          size: 16,
          color: tokens.ink,
        ),
        child: Flexible(
          child: Text(
            context.l10n.scanOpenFullRecord,
            textAlign: TextAlign.center,
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: tokens.ink,
            ),
          ),
        ),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final stackButtons = constraints.maxWidth < 380 || textScale > 17;
            if (stackButtons) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  recordVisitButton,
                  const SizedBox(height: 8),
                  openRecordButton,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: recordVisitButton),
                const SizedBox(width: 10),
                Expanded(child: openRecordButton),
              ],
            );
          },
        ),
        if (onReset != null) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: FButton(
              key: const Key('triage_scan_again_action'),
              variant: .secondary,
              onPress: onReset,
              child: Text(
                context.l10n.scanNewScan,
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
