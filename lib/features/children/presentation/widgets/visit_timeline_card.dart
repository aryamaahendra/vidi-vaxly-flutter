import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/children_providers.dart';

/// Chronological Visit Timeline matching ChildDetailPage.tsx:
/// External header with visit count, individual visit cards (ochreSoft for drafts),
/// inline Edit Draft / Commit Visit footer, and commit confirmation dialog.
class VisitTimelineCard extends ConsumerStatefulWidget {
  const VisitTimelineCard({super.key, required this.child});

  final ChildDetail child;

  @override
  ConsumerState<VisitTimelineCard> createState() => _VisitTimelineCardState();
}

class _VisitTimelineCardState extends ConsumerState<VisitTimelineCard> {
  String? _committingVisitId;

  Future<void> _confirmAndCommitDraft(Visit visit) async {
    if (_committingVisitId != null) return;
    final l10n = context.l10n;
    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (ctx, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (ctx, dialogStyle) {
          final maxHeight = MediaQuery.sizeOf(ctx).height * 0.75;
          return ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.visitCommitDialogTitle,
                    style: AppTheme.displayTextStyle(
                      ctx,
                      fontSize: ctx.theme.typography.body.lg.fontSize,
                      color: ctx.visualTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.visitCommitDialogBody,
                    style: dialogStyle.bodyTextStyle.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      FButton(
                        variant: .outline,
                        onPress: () => Navigator.of(ctx).pop(false),
                        child: Text(l10n.commonCancel),
                      ),
                      FButton(
                        key: const Key('confirm_commit_draft_button'),
                        onPress: () => Navigator.of(ctx).pop(true),
                        child: Text(l10n.visitCommitButton),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (confirmed == true && mounted) {
      await _commitVisit(visit);
    }
  }

  Future<void> _commitVisit(Visit visit, {bool forceOutbox = false}) async {
    if (_committingVisitId != null) return;
    setState(() => _committingVisitId = visit.id);
    var timedOut = false;
    try {
      final repository = ref.read(visitsRepositoryProvider);
      if (forceOutbox) {
        await repository.saveCommitVisitToOutbox(visit.id);
      } else {
        await repository.commitVisit(visit.id);
      }

      if (!mounted) return;

      ref.invalidate(childVisitsProvider(widget.child.id));
      ref.invalidate(childGrowthHistoryProvider(widget.child.id));
      ref.invalidate(childPriorImmunizationsProvider(widget.child.id));
      ref.invalidate(
        immunizationStatusProvider(
          ImmunizationStatusQuery(childId: widget.child.id),
        ),
      );
      ref.invalidate(childDetailProvider(widget.child.id));
      ref.read(clinicalEpochProvider.notifier).notifyMutation();

      final isOfflineQueued =
          !ref.read(connectivityProvider).isEffectivelyOnline ||
          forceOutbox ||
          visit.isLocalOnly;
      showFToast(
        context: context,
        title: LocalizedText(
          (l10n) => isOfflineQueued
              ? l10n.visitCommitQueuedToast
              : l10n.visitCommittedToast,
        ),
      );
    } on AmbiguousWriteTimeoutException {
      timedOut = true;
    } catch (e) {
      if (mounted) {
        showFToast(
          context: context,
          title: LocalizedText((l10n) => localizeError(e, l10n)),
          variant: .destructive,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _committingVisitId = null);
      }
    }

    if (timedOut && mounted) {
      await showAmbiguousWriteTimeoutDialog(
        context,
        onSaveToOutbox: () => _commitVisit(visit, forceOutbox: true),
        onRetry: () => _commitVisit(visit),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final visitsAsync = ref.watch(childVisitsProvider(widget.child.id));
    final visitCount = visitsAsync.hasValue ? visitsAsync.value!.length : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.visitTimelineTitle,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 16,
                  color: tokens.ink,
                ),
              ),
            ),
            if (visitCount != null)
              Text(
                l10n.visitTimelineCount(visitCount),
                style: AppTheme.monoTextStyle(
                  context,
                  fontSize: 12,
                  color: tokens.inkMuted,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        visitsAsync.when(
          data: (visits) {
            if (visits.isEmpty) {
              return AppSurfaceCard(
                padding: const EdgeInsets.all(20),
                child: Text(
                  l10n.visitTimelineEmpty,
                  textAlign: TextAlign.center,
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
              );
            }

            final sortedVisits = List<Visit>.from(visits)
              ..sort((a, b) => b.visitDate.compareTo(a.visitDate));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < sortedVisits.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _VisitCard(
                    childId: widget.child.id,
                    visit: sortedVisits[i],
                    isCommitting: _committingVisitId == sortedVisits[i].id,
                    onCommit: _committingVisitId != null
                        ? null
                        : () => _confirmAndCommitDraft(sortedVisits[i]),
                  ),
                ],
              ],
            );
          },
          loading: () => const AppSurfaceCard(
            padding: EdgeInsets.all(24),
            child: Center(child: FCircularProgress()),
          ),
          error: (err, _) => AppSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Icon(RemixIcons.error_warning_line, color: tokens.crimson),
                const SizedBox(height: 8),
                Text(
                  l10n.visitTimelineLoadError,
                  style: typography.body.sm.copyWith(color: tokens.crimson),
                ),
                const SizedBox(height: 8),
                FButton(
                  variant: .ghost,
                  onPress: () =>
                      ref.invalidate(childVisitsProvider(widget.child.id)),
                  child: Text(l10n.commonRetry),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({
    required this.childId,
    required this.visit,
    required this.onCommit,
    this.isCommitting = false,
  });

  final String childId;
  final Visit visit;
  final VoidCallback? onCommit;
  final bool isCommitting;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final isDraft = !visit.isCommitted;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      color: isDraft ? tokens.ochreSoft : tokens.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Date + estimated flag + status label (wraps when narrow/scaled)
          Wrap(
            spacing: 8,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    RemixIcons.calendar_line,
                    size: 14,
                    color: tokens.inkMuted,
                  ),
                  Text(
                    formatUtcDate(visit.visitDate, l10n: l10n),
                    style: AppTheme.monoTextStyle(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                  if (visit.isDateEstimated)
                    Text(
                      l10n.visitEstimatedBadge,
                      style: typography.body.xs2.copyWith(
                        color: tokens.inkMuted,
                      ),
                    ),
                ],
              ),
              Text(
                isDraft ? l10n.visitStatusDraft : l10n.visitStatusCommitted,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDraft ? tokens.warnText : tokens.tealDeep,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Facility · Recorded by · Temperature
          Wrap(
            spacing: 6,
            runSpacing: 2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                visit.facility.name,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w500,
                  color: tokens.ink,
                ),
              ),
              Text(
                '·',
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
              ),
              Text(
                l10n.visitRecordedBy(visit.recordedBy.name),
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
              ),
              if (visit.committedBy != null) ...[
                Text(
                  '·',
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
                Text(
                  l10n.visitCommittedBy(visit.committedBy!.name),
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
              ],
              if (visit.temperature != null) ...[
                Text(
                  '·',
                  style: typography.body.xs.copyWith(color: tokens.inkMuted),
                ),
                Text(
                  '${visit.temperature!.toStringAsFixed(1)}°C',
                  style: AppTheme.monoTextStyle(
                    context,
                    fontSize: 12,
                    color: tokens.inkMuted,
                  ),
                ),
              ],
            ],
          ),

          if (visit.immunizations.isNotEmpty) ...[
            const SizedBox(height: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < visit.immunizations.length; i++) ...[
                  if (i > 0) const SizedBox(height: 6),
                  Builder(
                    builder: (context) {
                      final record = visit.immunizations[i];
                      final hasLot =
                          record.lotBatch != null &&
                          record.lotBatch!.trim().isNotEmpty;
                      return Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(
                            tokens.innerRadius,
                          ),
                          border: Border.all(color: tokens.divider),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text.rich(
                                TextSpan(
                                  style: typography.body.xs,
                                  children: [
                                    TextSpan(
                                      text: record.vaccineNameSnapshot,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        color: tokens.ink,
                                      ),
                                    ),
                                    TextSpan(
                                      text:
                                          ' ${l10n.immunizationDoseLabel(record.doseNumber)}',
                                      style: TextStyle(color: tokens.inkMuted),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.paperAlt,
                                borderRadius: BorderRadius.circular(
                                  tokens.badgeRadius,
                                ),
                              ),
                              child: Text(
                                hasLot
                                    ? l10n.visitLotBadge(record.lotBatch!)
                                    : l10n.visitNoLot,
                                style: AppTheme.monoTextStyle(
                                  context,
                                  fontSize: 10,
                                  color: tokens.inkMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ],

          if (visit.growthMeasurement != null) ...[
            const SizedBox(height: 8),
            Text(
              l10n.visitGrowthPrefix(
                [
                  '${visit.growthMeasurement!.weightKg.toStringAsFixed(1)} kg',
                  '${visit.growthMeasurement!.heightCm.toStringAsFixed(1)} cm',
                  if (visit.growthMeasurement!.headCircumferenceCm != null)
                    l10n.scanHeadCircShort(
                      visit.growthMeasurement!.headCircumferenceCm!
                          .toStringAsFixed(1),
                    ),
                ].join(' · '),
              ),
              style: AppTheme.monoTextStyle(
                context,
                fontSize: 12,
                color: tokens.ink,
              ),
            ),
          ],

          if (visit.kipiReports.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: tokens.coralSoft,
                borderRadius: BorderRadius.circular(tokens.innerRadius),
                border: Border.all(color: tokens.dangerBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.visitKipiReportsCount(visit.kipiReports.length),
                    style: typography.body.xs.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.crimson,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final k in visit.kipiReports)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            k.reactionTypeNameSnapshot,
                            style: typography.body.xs.copyWith(
                              fontWeight: FontWeight.w700,
                              color: tokens.crimson,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.visitKipiFromImmunization(
                              k.immunizationRecord.vaccineNameSnapshot,
                              k.immunizationRecord.doseNumber,
                            ),
                            style: typography.body.xs2.copyWith(
                              color: tokens.crimson.withValues(alpha: 0.85),
                            ),
                          ),
                          if (k.notes != null && k.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: tokens.dangerIconBg.withValues(
                                  alpha: 0.6,
                                ),
                                borderRadius: BorderRadius.circular(
                                  tokens.badgeRadius,
                                ),
                              ),
                              child: Text(
                                k.notes!,
                                style: typography.body.xs.copyWith(
                                  color: tokens.crimson,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],

          if (isDraft) ...[
            const SizedBox(height: 10),
            Container(height: 1, color: tokens.divider),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FTappable(
                    key: Key('edit_draft_button_${visit.id}'),
                    onPress: (isCommitting || onCommit == null)
                        ? null
                        : () => context.push(
                            '/children/$childId/visits/${visit.id}/edit',
                          ),
                    builder: (_, _, child) => child!,
                    child: Opacity(
                      opacity: (isCommitting || onCommit == null) ? 0.5 : 1,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.surface,
                          borderRadius: BorderRadius.circular(
                            tokens.buttonRadius,
                          ),
                          border: Border.all(
                            color: tokens.borderColor,
                            width: tokens.borderWidth,
                          ),
                        ),
                        child: Text(
                          l10n.visitEditDraftButton,
                          textAlign: TextAlign.center,
                          style: typography.body.xs.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FTappable(
                    key: Key('commit_draft_button_${visit.id}'),
                    onPress: onCommit,
                    builder: (_, _, child) => child!,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 48),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.primary,
                        borderRadius: BorderRadius.circular(
                          tokens.buttonRadius,
                        ),
                        border: Border.all(
                          color: tokens.borderColor,
                          width: tokens.borderWidth,
                        ),
                      ),
                      child: Text(
                        isCommitting
                            ? l10n.visitCommittingButton
                            : l10n.visitCommitButton,
                        textAlign: TextAlign.center,
                        style: typography.body.xs.copyWith(
                          fontWeight: FontWeight.w700,
                          color: tokens.onPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
