import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../core/connectivity/connectivity_provider.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/widgets/ambiguous_write_timeout_dialog.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/children_providers.dart';
import 'kms_card.dart';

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
    final confirmed = await showFDialog<bool>(
      context: context,
      builder: (ctx, style, animation) => FDialog(
        style: style,
        animation: animation,
        builder: (ctx, dialogStyle) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Commit Clinical Visit?', style: dialogStyle.titleTextStyle),
              const SizedBox(height: 8),
              Text(
                'Once committed, this clinical visit becomes permanent and can no longer be edited.',
                style: dialogStyle.bodyTextStyle,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FButton(
                      variant: .outline,
                      onPress: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FButton(
                      key: const Key('confirm_commit_draft_button'),
                      onPress: () => Navigator.of(ctx).pop(true),
                      child: const Text('Commit Visit'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
        title: Text(
          isOfflineQueued
              ? 'Visit commit queued in Sync Outbox.'
              : 'Visit committed and immunization status updated.',
        ),
      );
    } on AmbiguousWriteTimeoutException {
      timedOut = true;
    } catch (e) {
      if (mounted) {
        showFToast(
          context: context,
          title: Text('Failed to commit visit draft: $e'),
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
    final visitsAsync = ref.watch(childVisitsProvider(widget.child.id));
    final visitCount = visitsAsync.value?.length ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Visit Timeline',
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 16,
                  color: tokens.ink,
                ),
              ),
            ),
            Text(
              '$visitCount visits',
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
                  'No visits recorded yet.',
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
                Icon(FLucideIcons.alertCircle, color: tokens.crimson),
                const SizedBox(height: 8),
                Text(
                  'Failed to load visits',
                  style: typography.body.sm.copyWith(color: tokens.crimson),
                ),
                const SizedBox(height: 8),
                FButton(
                  variant: .ghost,
                  onPress: () =>
                      ref.invalidate(childVisitsProvider(widget.child.id)),
                  child: const Text('Retry'),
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
    final isDraft = !visit.isCommitted;

    return AppSurfaceCard(
      padding: const EdgeInsets.all(14),
      color: isDraft ? tokens.ochreSoft : tokens.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Date + Status label
          Row(
            children: [
              Icon(FLucideIcons.calendar, size: 14, color: tokens.inkMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Row(
                  children: [
                    Text(
                      KmsCard.formatDate(visit.visitDate),
                      style: AppTheme.monoTextStyle(
                        context,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tokens.ink,
                      ),
                    ),
                    if (visit.isDateEstimated) ...[
                      const SizedBox(width: 4),
                      Text(
                        '(Est.)',
                        style: typography.body.xs2.copyWith(
                          color: tokens.inkMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                isDraft ? 'DRAFT' : 'COMMITTED',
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
                'By ${visit.recordedBy.name}',
                style: typography.body.xs.copyWith(color: tokens.inkMuted),
              ),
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
            const SizedBox(height: 8),
            Text(
              'Vaccines: ${visit.immunizations.map((i) => '${i.vaccineNameSnapshot} #${i.doseNumber}${i.lotBatch != null && i.lotBatch!.isNotEmpty ? ' (${i.lotBatch})' : ''}').join(', ')}',
              style: typography.body.xs.copyWith(
                fontWeight: FontWeight.w600,
                color: tokens.tealDeep,
              ),
            ),
          ],

          if (visit.growthMeasurement != null) ...[
            const SizedBox(height: 8),
            Text(
              'Growth: ${['${visit.growthMeasurement!.weightKg.toStringAsFixed(1)} kg', '${visit.growthMeasurement!.heightCm.toStringAsFixed(1)} cm', if (visit.growthMeasurement!.headCircumferenceCm != null) 'HC ${visit.growthMeasurement!.headCircumferenceCm!.toStringAsFixed(1)} cm'].join(' · ')}',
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
                    'KIPI Reports (${visit.kipiReports.length})',
                    style: typography.body.xs.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.crimson,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final k in visit.kipiReports)
                    Text.rich(
                      TextSpan(
                        style: typography.body.xs.copyWith(color: tokens.ink),
                        children: [
                          TextSpan(
                            text: k.reactionTypeNameSnapshot,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          if (k.notes != null && k.notes!.isNotEmpty)
                            TextSpan(text: ' — ${k.notes}'),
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
                    onPress: () => context.push(
                      '/children/$childId/visits/${visit.id}/edit',
                    ),
                    builder: (_, _, child) => child!,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 40),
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
                        'Edit Draft',
                        style: typography.body.xs.copyWith(
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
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
                      constraints: const BoxConstraints(minHeight: 40),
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
                        isCommitting ? 'Committing…' : 'Commit Visit',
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
