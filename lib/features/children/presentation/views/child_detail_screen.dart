import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../providers/children_providers.dart';
import '../widgets/growth_measurement_card.dart';
import '../widgets/guardian_card.dart';
import '../widgets/immunization_status_card.dart';
import '../widgets/kms_card.dart';
import '../widgets/visit_timeline_card.dart';

/// Responsive Clinical Child Detail profile (`/children/:id`).
///
/// Features:
/// - Responsive layout switching between stacked single column (< 840px)
///   and 1/3 (left) + 2/3 (right) split (>= 840px) using `ResponsiveBuilder`
///   and `ContentConstraint(maxWidth: 1200)`.
/// - Reuses the exact same extracted section widget classes between both layouts.
/// - Top app bar with back navigation, Child Name & MRID, and actions:
///   - Edit Child (`/children/:id/edit`)
///   - Record Visit (`/children/:id/visits/new`) with Staff 0-facility guard.
/// - Prominent warning banners for contraindications and disabilities.
class ChildDetailScreen extends ConsumerWidget {
  const ChildDetailScreen({super.key, required this.childId});

  final String childId;

  void _onRecordVisit(BuildContext context, WidgetRef ref) {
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
    context.push('/children/$childId/visits/new');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final childDetailAsync = ref.watch(childDetailProvider(childId));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('child_detail_back_button'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/children');
            }
          },
        ),
        title: childDetailAsync.maybeWhen(
          data: (child) => Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                child.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                child.medicalRecordId,
                style: theme.textTheme.labelSmall?.copyWith(
                  fontFamily: 'monospace',
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          orElse: () => const Text('Child Clinical Profile'),
        ),
        actions: [
          IconButton(
            key: const Key('child_detail_edit_button'),
            tooltip: 'Edit Child',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/children/$childId/edit'),
          ),
          IconButton(
            key: const Key('child_detail_record_visit_button'),
            tooltip: 'Record Visit',
            icon: const Icon(Icons.post_add_rounded),
            onPressed: () => _onRecordVisit(context, ref),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: childDetailAsync.when(
          data: (child) => _ChildDetailContent(
            child: child,
            onRecordVisit: () => _onRecordVisit(context, ref),
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (err, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 48, color: colorScheme.error),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load child clinical profile',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        ref.invalidate(childDetailProvider(childId)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChildDetailContent extends StatelessWidget {
  const _ChildDetailContent({required this.child, required this.onRecordVisit});

  final ChildDetail child;
  final VoidCallback onRecordVisit;

  @override
  Widget build(BuildContext context) {
    // Reusable extracted section instances
    final kmsCard = KmsCard(child: child);
    final guardianCard = GuardianCard(child: child);
    final immunizationCard = ImmunizationStatusCard(childId: child.id);
    final growthCard = GrowthMeasurementCard(child: child);
    final timelineCard = VisitTimelineCard(child: child);

    return SingleChildScrollView(
      child: ContentConstraint(
        maxWidth: 1200,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Prominent Warning Banners for Contraindications and Disabilities
            _buildAlertBanners(context),

            // Responsive Layout: 1/3 + 2/3 split on Expanded+ (>=840px), stacked on Compact/Medium (<840px)
            ResponsiveBuilder(
              compact: _buildStackedLayout(
                kmsCard: kmsCard,
                guardianCard: guardianCard,
                immunizationCard: immunizationCard,
                growthCard: growthCard,
                timelineCard: timelineCard,
              ),
              expanded: _buildSplitLayout(
                kmsCard: kmsCard,
                guardianCard: guardianCard,
                immunizationCard: immunizationCard,
                growthCard: growthCard,
                timelineCard: timelineCard,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAlertBanners(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final hasContraindications =
        child.contraindicationNotes != null &&
        child.contraindicationNotes!.trim().isNotEmpty;
    final hasDisability =
        child.disability != null && child.disability!.trim().isNotEmpty;

    if (!hasContraindications && !hasDisability) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          if (hasContraindications)
            Container(
              key: const Key('contraindication_alert_banner'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: colorScheme.error),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_rounded,
                    color: colorScheme.onErrorContainer,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CLINICAL CONTRAINDICATION ALERT',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          child.contraindicationNotes!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onErrorContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          if (hasDisability)
            Container(
              key: const Key('disability_alert_banner'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade700),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.accessible_rounded,
                    color: Colors.amber.shade900,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'RECORDED DISABILITY / SPECIAL CARE',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: Colors.amber.shade900,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          child.disability!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Compact & Medium Viewport (< 840px): Stacked single column
  Widget _buildStackedLayout({
    required Widget kmsCard,
    required Widget guardianCard,
    required Widget immunizationCard,
    required Widget growthCard,
    required Widget timelineCard,
  }) {
    return Column(
      key: const Key('child_detail_stacked_layout'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        kmsCard,
        const SizedBox(height: 16),
        guardianCard,
        const SizedBox(height: 16),
        immunizationCard,
        const SizedBox(height: 16),
        growthCard,
        const SizedBox(height: 16),
        timelineCard,
      ],
    );
  }

  /// Expanded Viewport (>= 840px): 1/3 (Left) + 2/3 (Right) two-column split
  Widget _buildSplitLayout({
    required Widget kmsCard,
    required Widget guardianCard,
    required Widget immunizationCard,
    required Widget growthCard,
    required Widget timelineCard,
  }) {
    return Row(
      key: const Key('child_detail_split_layout'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Column (1/3 flex: 1): KMS Card, Guardians
        Expanded(
          flex: 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [kmsCard, const SizedBox(height: 16), guardianCard],
          ),
        ),
        const SizedBox(width: 20),
        // Right Column (2/3 flex: 2): Immunization Matrix, Growth Trend Chart, Visit Timeline
        Expanded(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              immunizationCard,
              const SizedBox(height: 16),
              growthCard,
              const SizedBox(height: 16),
              timelineCard,
            ],
          ),
        ),
      ],
    );
  }
}
