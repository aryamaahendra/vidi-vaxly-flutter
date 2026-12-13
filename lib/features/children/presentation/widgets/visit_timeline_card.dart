import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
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
class VisitTimelineCard extends ConsumerWidget {
  const VisitTimelineCard({super.key, required this.child});

  final ChildDetail child;

  Future<void> _confirmAndCommitDraft(
    BuildContext context,
    WidgetRef ref,
    Visit visit,
  ) async {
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

    if (confirmed == true && context.mounted) {
      await _commitVisit(context, ref, visit);
    }
  }

  Future<void> _commitVisit(
    BuildContext context,
    WidgetRef ref,
    Visit visit, {
    bool forceOutbox = false,
  }) async {
    try {
      final repository = ref.read(visitsRepositoryProvider);
      if (forceOutbox) {
        await repository.saveCommitVisitToOutbox(visit.id);
      } else {
        await repository.commitVisit(visit.id);
      }

      ref.invalidate(childVisitsProvider(child.id));
      ref.invalidate(childGrowthHistoryProvider(child.id));
      ref.invalidate(childPriorImmunizationsProvider(child.id));
      ref.invalidate(
        immunizationStatusProvider(ImmunizationStatusQuery(childId: child.id)),
      );
      ref.invalidate(childDetailProvider(child.id));
      ref.read(clinicalEpochProvider.notifier).notifyMutation();

      if (context.mounted) {
        showFToast(
          context: context,
          title: Text(
            forceOutbox
                ? 'Visit commit saved to Sync Outbox.'
                : 'Visit committed and immunization status updated.',
          ),
        );
      }
    } on AmbiguousWriteTimeoutException {
      if (!context.mounted) return;
      await showAmbiguousWriteTimeoutDialog(
        context,
        onSaveToOutbox: () =>
            _commitVisit(context, ref, visit, forceOutbox: true),
        onRetry: () => _commitVisit(context, ref, visit),
      );
    } catch (e) {
      if (context.mounted) {
        showFToast(
          context: context,
          title: Text('Failed to commit visit draft: $e'),
          variant: .destructive,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final visitsAsync = ref.watch(childVisitsProvider(child.id));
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
                    childId: child.id,
                    visit: sortedVisits[i],
                    onCommit: () =>
                        _confirmAndCommitDraft(context, ref, sortedVisits[i]),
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
                  onPress: () => ref.invalidate(childVisitsProvider(child.id)),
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
  });

  final String childId;
  final Visit visit;
  final VoidCallback onCommit;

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
                        'Commit Visit',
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
