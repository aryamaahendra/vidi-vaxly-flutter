import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../providers/children_providers.dart';
import '../widgets/child_demographics_card.dart';
import '../widgets/growth_measurement_card.dart';
import '../widgets/guardian_card.dart';
import '../widgets/immunization_status_card.dart';
import '../widgets/kms_card.dart';
import '../widgets/visit_timeline_card.dart';

/// Responsive Clinical Child Detail profile (`/children/:id`) matching ChildDetailPage.tsx.
class ChildDetailScreen extends ConsumerWidget {
  const ChildDetailScreen({super.key, required this.childId});

  final String childId;

  void _onBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/children');
    }
  }

  void _onRecordVisit(BuildContext context, WidgetRef ref) {
    final myFacilities = ref.read(myFacilitiesProvider).value ?? const [];
    if (myFacilities.isEmpty) {
      showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.cannotRecordVisitNoFacilities),
        variant: .destructive,
      );
      return;
    }
    context.push('/children/$childId/visits/new');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final childDetailAsync = ref.watch(childDetailProvider(childId));

    return FScaffold(
      childPad: false,
      child: SafeArea(
        child: childDetailAsync.when(
          data: (child) => SingleChildScrollView(
            child: ContentConstraint(
              maxWidth: 1200,
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                context.floatingDockBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _DetailHeaderRow(
                    childName: child.name,
                    onBack: () => _onBack(context),
                    onEdit: () => context.push('/children/$childId/edit'),
                    onVisit: () => _onRecordVisit(context, ref),
                  ),
                  const SizedBox(height: 20),
                  _ChildDetailContent(child: child),
                ],
              ),
            ),
          ),
          loading: () => const Center(child: FCircularProgress()),
          error: (err, _) => SingleChildScrollView(
            child: ContentConstraint(
              maxWidth: 1200,
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                context.floatingDockBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      _BackIconButton(onPress: () => _onBack(context)),
                      const SizedBox(width: 8),
                      Text(
                        l10n.childDetailNotFoundTitle,
                        style: AppTheme.displayTextStyle(context, fontSize: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppSurfaceCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Icon(
                          FLucideIcons.alertCircle,
                          size: 36,
                          color: tokens.crimson,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l10n.childDetailErrorTitle,
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          localizeError(err, l10n),
                          textAlign: TextAlign.center,
                          style: typography.body.xs.copyWith(
                            color: tokens.inkMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 10,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            FButton(
                              variant: .outline,
                              onPress: () => _onBack(context),
                              child: Text(l10n.childDetailBackToRoster),
                            ),
                            FButton(
                              onPress: () =>
                                  ref.invalidate(childDetailProvider(childId)),
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                      ],
                    ),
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

class _BackIconButton extends StatelessWidget {
  const _BackIconButton({required this.onPress});

  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    return Semantics(
      button: true,
      label: context.l10n.childDetailBack,
      child: FTappable(
        key: const Key('child_detail_back_button'),
        onPress: onPress,
        builder: (_, _, child) => child!,
        child: Container(
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.inputRadius),
          ),
          child: Icon(FLucideIcons.arrowLeft, size: 20, color: tokens.ink),
        ),
      ),
    );
  }
}

class _DetailHeaderRow extends StatelessWidget {
  const _DetailHeaderRow({
    required this.childName,
    required this.onBack,
    required this.onEdit,
    required this.onVisit,
  });

  final String childName;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onVisit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;

    return Row(
      children: [
        _BackIconButton(onPress: onBack),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            l10n.childDetailTitle,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.displayTextStyle(
              context,
              fontSize: 18,
              color: tokens.ink,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Semantics(
          button: true,
          label: l10n.childDetailEditSemantics(childName),
          child: FTappable(
            key: const Key('child_detail_edit_button'),
            onPress: onEdit,
            builder: (_, _, child) => child!,
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(FLucideIcons.edit3, size: 14, color: tokens.ink),
                  const SizedBox(width: 4),
                  Text(
                    l10n.childDetailEdit,
                    style: typography.body.xs.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Semantics(
          button: true,
          label: l10n.childDetailRecordVisitSemantics(childName),
          child: FTappable(
            key: const Key('child_detail_record_visit_button'),
            onPress: onVisit,
            builder: (_, _, child) => child!,
            child: Container(
              constraints: const BoxConstraints(minHeight: 38),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: tokens.primary,
                borderRadius: BorderRadius.circular(tokens.buttonRadius),
                border: Border.all(
                  color: tokens.borderColor,
                  width: tokens.borderWidth,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    FLucideIcons.stethoscope,
                    size: 14,
                    color: tokens.onPrimary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    l10n.childDetailVisit,
                    style: typography.body.xs.copyWith(
                      fontWeight: FontWeight.w700,
                      color: tokens.onPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ChildDetailContent extends StatelessWidget {
  const _ChildDetailContent({required this.child});

  final ChildDetail child;

  @override
  Widget build(BuildContext context) {
    final demographicsCard = ChildDemographicsCard(child: child);
    final kmsCard = KmsCard(child: child);
    final guardianCard = GuardianCard(child: child);
    final immunizationCard = ImmunizationStatusCard(childId: child.id);
    final growthCard = GrowthMeasurementCard(child: child);
    final timelineCard = VisitTimelineCard(child: child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildAlertBanners(context),
        ResponsiveBuilder(
          compact: Column(
            key: const Key('child_detail_stacked_layout'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              demographicsCard,
              const SizedBox(height: 20),
              kmsCard,
              const SizedBox(height: 20),
              guardianCard,
              const SizedBox(height: 20),
              immunizationCard,
              const SizedBox(height: 20),
              growthCard,
              const SizedBox(height: 20),
              timelineCard,
            ],
          ),
          expanded: Row(
            key: const Key('child_detail_split_layout'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    demographicsCard,
                    const SizedBox(height: 20),
                    kmsCard,
                    const SizedBox(height: 20),
                    guardianCard,
                  ],
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    immunizationCard,
                    const SizedBox(height: 20),
                    growthCard,
                    const SizedBox(height: 20),
                    timelineCard,
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAlertBanners(BuildContext context) {
    final l10n = context.l10n;
    final hasContraindications =
        child.contraindicationNotes != null &&
        child.contraindicationNotes!.trim().isNotEmpty;
    final hasDisability =
        child.disability != null && child.disability!.trim().isNotEmpty;

    if (!hasContraindications && !hasDisability) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        children: [
          if (hasContraindications)
            AppAlertBanner(
              key: const Key('contraindication_alert_banner'),
              tone: AppAlertTone.danger,
              icon: FLucideIcons.alertTriangle,
              title: l10n.childDetailContraindications,
              message: child.contraindicationNotes!,
            ),
          if (hasContraindications && hasDisability) const SizedBox(height: 12),
          if (hasDisability)
            AppAlertBanner(
              key: const Key('disability_alert_banner'),
              tone: AppAlertTone.warning,
              icon: FLucideIcons.alertCircle,
              title: l10n.childDetailSpecialCare,
              message: child.disability!,
            ),
        ],
      ),
    );
  }
}
