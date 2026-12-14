import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/auth/session_provider.dart';
import '../../../../shared/models/child_guardian.dart';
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

  String _formatAge(DateTime dob) {
    final now = DateTime.now();
    final months = (now.year - dob.year) * 12 + (now.month - dob.month);
    if (months < 0) return 'Newborn';
    if (months < 24) return '$months mo';
    final years = months ~/ 12;
    final remMonths = months % 12;
    return remMonths == 0 ? '$years yr' : '$years yr $remMonths mo';
  }

  String _formatDate(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  String _formatSexLabel(ChildSex sex) {
    return sex == ChildSex.female ? 'Female' : 'Male';
  }

  String _formatStatusLabel(ChildOverallStatus status) {
    return switch (status) {
      ChildOverallStatus.overdue => 'Overdue',
      ChildOverallStatus.completeForAge => 'Complete for Age',
      ChildOverallStatus.upToDate => 'Up to Date',
    };
  }

  String _formatRelationshipLabel(String rel) {
    if (rel.isEmpty) return rel;
    return rel[0].toUpperCase() + rel.substring(1);
  }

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
              title: 'Clinical Contraindications',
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
              title: 'Disability / Special Care',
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
            _buildZeroFacilityNotice(theme, tokens),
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
                    ? 'Provisional · Pending Sync'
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
                    _formatAge(triage.dateOfBirth),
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
                    _formatSexLabel(triage.sex),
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
                      'Blood ${triage.bloodType!.toWire()}',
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
            _formatStatusLabel(overallStatus),
            style: theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w700,
              color: isOverdue
                  ? clinicalColors.overdue
                  : clinicalColors.upToDate,
            ),
          )
        else
          const StatusBadge(
            key: Key('triage_offline_status_badge'),
            label: 'Status available when online',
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
    final totalScheduled = totalFromVaccines > 0
        ? totalFromVaccines
        : (status.seriesCompletion?.totalSeries ?? status.dosesCompleted);
    final completionPct = totalScheduled > 0
        ? ((status.dosesCompleted / totalScheduled) * 100).round()
        : 0;

    return Container(
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.divider, width: 1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Immunization Series',
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              Text(
                '${status.dosesCompleted}/$totalScheduled ($completionPct%)',
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
          if (status.overdueDoses.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Overdue: ${status.overdueDoses.map(_formatDoseLabel).join(', ')}',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: clinicalColors.overdue,
              ),
            ),
          ],
          if (status.dosesDueToday.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Due today: ${status.dosesDueToday.map(_formatDoseLabel).join(', ')}',
              style: theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.ink,
              ),
            ),
          ],
          if (status.nextDueDoses.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Next due: ${status.nextDueDoses.map(_formatDoseLabel).join(', ')}',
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Latest Growth',
                style: theme.typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
              Text(
                _formatDate(growth.visitDate),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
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
                  'HC ${growth.headCircumferenceCm!.toStringAsFixed(1)} cm',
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
            'Guardians',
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
    return Row(
      children: [
        Expanded(
          child: Text(
            '${guardian.name} (${_formatRelationshipLabel(guardian.relationship)})',
            style: theme.typography.body.xs.copyWith(color: tokens.ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (phone != null && phone.isNotEmpty) ...[
          const SizedBox(width: 8),
          Semantics(
            label: 'Copy $phone',
            button: true,
            child: FTappable(
              onPress: () {
                Clipboard.setData(ClipboardData(text: phone));
                showFToast(
                  context: context,
                  title: Text('Copied $phone'),
                  duration: const Duration(seconds: 2),
                );
              },
              builder: (_, _, child) => child!,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 28),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        phone,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: 11,
                          color: tokens.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(FLucideIcons.copy, size: 12, color: tokens.ink),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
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
            'Recent Visits',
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
                text: _formatDate(visit.visitDate),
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

  Widget _buildZeroFacilityNotice(FThemeData theme, AppVisualTokens tokens) {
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
                FLucideIcons.alertTriangle,
                size: 16,
                color: tokens.warnText,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Record Visit is disabled because your account has 0 assigned facilities.',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46),
                child: FButton(
                  key: const Key('triage_record_visit_button'),
                  style: .delta(
                    decoration: .delta([
                      .all(
                        .value(
                          BoxDecoration(
                            color: theme.colors.primary,
                            borderRadius: BorderRadius.circular(
                              tokens.buttonRadius,
                            ),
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
                    FLucideIcons.stethoscope,
                    size: 16,
                    color: tokens.onPrimary,
                  ),
                  child: Flexible(
                    child: Text(
                      'Record Visit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.xs.copyWith(
                        fontWeight: FontWeight.w700,
                        color: tokens.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 46),
                child: FButton(
                  key: const Key('triage_open_record_button'),
                  variant: .outline,
                  onPress: () => context.push('/children/${triage.id}'),
                  suffix: Icon(
                    FLucideIcons.chevronRight,
                    size: 16,
                    color: tokens.ink,
                  ),
                  child: Flexible(
                    child: Text(
                      'Open Full Record',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.typography.body.xs.copyWith(
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (onReset != null) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42),
            child: FButton(
              key: const Key('triage_scan_again_action'),
              variant: .secondary,
              onPress: onReset,
              child: Text(
                'New Scan',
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
