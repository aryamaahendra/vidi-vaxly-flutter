import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/clinical_events_provider.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/providers/visit_providers.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../providers/children_providers.dart';
import 'kms_card.dart';

/// Chronological visit timeline card displaying recorded clinical visits,
/// administered vaccines, vitals, growth measurements, KIPI adverse events,
/// draft editing, and commit confirmation dialog.
class VisitTimelineCard extends ConsumerWidget {
  const VisitTimelineCard({super.key, required this.child});

  final ChildDetail child;

  void _onRecordVisitPressed(BuildContext context, WidgetRef ref) {
    final myFacilities = ref.read(myFacilitiesProvider).value ?? const [];
    if (myFacilities.isEmpty) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Cannot record visit: You have no assigned health facilities.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    context.push('/children/${child.id}/visits/new');
  }

  Future<void> _confirmAndCommitDraft(
    BuildContext context,
    WidgetRef ref,
    Visit visit,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Commit Visit Draft?'),
        content: const Text(
          'Are you sure you want to commit this visit draft? This will finalize all administered doses and growth measurements.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('confirm_commit_draft_button'),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Commit Draft'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final repository = ref.read(visitsRepositoryProvider);
        await repository.commitVisit(visit.id);

        // Invalidate relevant providers to update all child UI sections
        ref.invalidate(childVisitsProvider(child.id));
        ref.invalidate(childGrowthHistoryProvider(child.id));
        ref.invalidate(childPriorImmunizationsProvider(child.id));
        ref.invalidate(
          immunizationStatusProvider(
            ImmunizationStatusQuery(childId: child.id),
          ),
        );
        ref.invalidate(childDetailProvider(child.id));
        ref.read(clinicalEpochProvider.notifier).notifyMutation();

        if (context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Visit draft successfully committed'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to commit visit draft: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final visitsAsync = ref.watch(childVisitsProvider(child.id));
    final myFacilities = ref.watch(myFacilitiesProvider).value ?? const [];
    final hasAssignedFacilities = myFacilities.isNotEmpty;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant.withAlpha(120)),
      ),
      color: colorScheme.surfaceContainerLowest,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header: Section title + Record Visit button
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  'Visit Timeline',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                FilledButton.icon(
                  key: const Key('timeline_record_visit_button'),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Record Visit'),
                  onPressed: hasAssignedFacilities
                      ? () => _onRecordVisitPressed(context, ref)
                      : () => _onRecordVisitPressed(
                          context,
                          ref,
                        ), // Trigger 0-facility guard
                ),
              ],
            ),
            const SizedBox(height: 16),

            visitsAsync.when(
              data: (visits) {
                if (visits.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_note_outlined,
                          size: 40,
                          color: colorScheme.onSurfaceVariant.withAlpha(150),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No clinical visits recorded yet.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Sort visits newest to oldest for timeline display
                final sortedVisits = List<Visit>.from(visits)
                  ..sort((a, b) => b.visitDate.compareTo(a.visitDate));

                return Column(
                  children: [
                    for (int i = 0; i < sortedVisits.length; i++) ...[
                      _buildVisitTile(
                        context,
                        ref,
                        sortedVisits[i],
                        isFirst: i == 0,
                        isLast: i == sortedVisits.length - 1,
                      ),
                      if (i < sortedVisits.length - 1)
                        const SizedBox(height: 16),
                    ],
                  ],
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(Icons.error_outline, color: colorScheme.error),
                      const SizedBox(height: 8),
                      Text(
                        'Failed to load visits',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.error,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () =>
                            ref.invalidate(childVisitsProvider(child.id)),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVisitTile(
    BuildContext context,
    WidgetRef ref,
    Visit visit, {
    required bool isFirst,
    required bool isLast,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isCommitted = visit.isCommitted;

    return Container(
      decoration: BoxDecoration(
        color: isCommitted
            ? colorScheme.surfaceContainerHighest.withAlpha(60)
            : colorScheme.primaryContainer.withAlpha(50),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isCommitted
              ? colorScheme.outlineVariant.withAlpha(80)
              : colorScheme.primary.withAlpha(120),
          width: isCommitted ? 1 : 1.5,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Visit Header: Date, Facility, Recorder, Status Badge
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.start,
            spacing: 8,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Icon(
                        Icons.event_outlined,
                        size: 16,
                        color: colorScheme.primary,
                      ),
                      Text(
                        KmsCard.formatDate(visit.visitDate),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      StatusBadge.fromStatus(
                        isCommitted ? 'COMMITTED' : 'UNCOMMITTED',
                        compact: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${visit.facility.name} • ${visit.recordedBy.name}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              // If draft: Edit Draft and Commit Draft buttons
              if (!isCommitted)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    OutlinedButton(
                      key: Key('edit_draft_button_${visit.id}'),
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () {
                        context.push(
                          '/children/${child.id}/visits/${visit.id}/edit',
                        );
                      },
                      child: const Text('Edit Draft'),
                    ),
                    FilledButton(
                      key: Key('commit_draft_button_${visit.id}'),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      onPressed: () =>
                          _confirmAndCommitDraft(context, ref, visit),
                      child: const Text('Commit Draft'),
                    ),
                  ],
                ),
            ],
          ),

          // Vitals (Temperature)
          if (visit.temperature != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  Icons.thermostat_outlined,
                  size: 16,
                  color: Colors.orange.shade800,
                ),
                const SizedBox(width: 6),
                Text(
                  'Temperature: ${visit.temperature}°C',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],

          // Administered Vaccines
          if (visit.immunizations.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text(
              'Administered Vaccines (${visit.immunizations.length}):',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            for (final imm in visit.immunizations)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    const Icon(
                      Icons.vaccines_outlined,
                      size: 14,
                      color: Colors.teal,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${imm.vaccineNameSnapshot} (Dose ${imm.doseNumber})'
                        '${imm.lotBatch != null ? ' • Lot: ${imm.lotBatch}' : ''}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),
          ],

          // Growth Measurements
          if (visit.growthMeasurement != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 2,
              children: [
                Icon(
                  Icons.straighten_rounded,
                  size: 14,
                  color: colorScheme.primary,
                ),
                Text(
                  'Growth: ${visit.growthMeasurement!.weightKg} kg, ${visit.growthMeasurement!.heightCm} cm'
                  '${visit.growthMeasurement!.headCircumferenceCm != null ? ', ${visit.growthMeasurement!.headCircumferenceCm} cm HC' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ],

          // KIPI Reports
          if (visit.kipiReports.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Text(
              'Reported KIPI Adverse Events (${visit.kipiReports.length}):',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.red.shade800,
              ),
            ),
            const SizedBox(height: 4),
            for (final kipi in visit.kipiReports)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 14,
                      color: Colors.red.shade700,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${kipi.reactionTypeNameSnapshot} for ${kipi.immunizationRecord.vaccineNameSnapshot} Dose ${kipi.immunizationRecord.doseNumber}'
                        '${kipi.notes != null ? ' — "${kipi.notes}"' : ''}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.red.shade900,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}
