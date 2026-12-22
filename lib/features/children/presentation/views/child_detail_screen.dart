import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../core/utils/breakpoints.dart';

import '../../../../app/theme.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/l10n/error_localizer.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/providers/reference_providers.dart';
import '../../../../shared/widgets/app_alert_banner.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../../../../shared/widgets/content_constraint.dart';
import '../../../../shared/widgets/responsive_builder.dart';
import '../providers/children_providers.dart';
import '../widgets/child_contraindication_card.dart';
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
    final facilitiesAsync = ref.read(myFacilitiesProvider);
    facilitiesAsync.when(
      loading: () => showFToast(
        context: context,
        title: LocalizedText((l10n) => l10n.childDetailFacilitiesLoading),
      ),
      error: (_, _) {
        ref.invalidate(myFacilitiesProvider);
        showFToast(
          context: context,
          title: LocalizedText((l10n) => l10n.childDetailFacilitiesError),
          variant: .destructive,
        );
      },
      data: (myFacilities) {
        if (myFacilities.isEmpty) {
          showFToast(
            context: context,
            title: LocalizedText((l10n) => l10n.cannotRecordVisitNoFacilities),
            variant: .destructive,
          );
          return;
        }
        context.push('/children/$childId/visits/new');
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final typography = context.theme.typography;
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    final childDetailAsync = ref.watch(childDetailProvider(childId));
    // Keep facility lookup warm and reactive for the Visit guard.
    final facilitiesAsync = ref.watch(myFacilitiesProvider);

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
                    facilitiesAsync: facilitiesAsync,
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
          error: (err, _) {
            final isNotFound =
                err is AppException && err.code == AppErrorCode.notFound;
            final headerTitle = isNotFound
                ? l10n.childDetailNotFoundTitle
                : l10n.childDetailErrorTitle;
            return SingleChildScrollView(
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
                        Expanded(
                          child: Text(
                            headerTitle,
                            style: AppTheme.displayTextStyle(
                              context,
                              fontSize: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppSurfaceCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            isNotFound
                                ? RemixIcons.user_unfollow_line
                                : RemixIcons.error_warning_line,
                            size: 36,
                            color: tokens.crimson,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            headerTitle,
                            textAlign: TextAlign.center,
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
                              if (!isNotFound)
                                FButton(
                                  onPress: () => ref.invalidate(
                                    childDetailProvider(childId),
                                  ),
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
            );
          },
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
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.inputRadius),
          ),
          child: Icon(RemixIcons.arrow_left_line, size: 20, color: tokens.ink),
        ),
      ),
    );
  }
}

class _DetailHeaderRow extends StatelessWidget {
  const _DetailHeaderRow({
    required this.childName,
    required this.facilitiesAsync,
    required this.onBack,
    required this.onEdit,
    required this.onVisit,
  });

  final String childName;
  final AsyncValue<List<Facility>> facilitiesAsync;
  final VoidCallback onBack;
  final VoidCallback onEdit;
  final VoidCallback onVisit;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final typography = context.theme.typography;
    final l10n = context.l10n;
    final isFacilitiesLoading = facilitiesAsync.isLoading;

    final editButton = Semantics(
      button: true,
      label: l10n.childDetailEditSemantics(childName),
      child: FTappable(
        key: const Key('child_detail_edit_button'),
        onPress: onEdit,
        builder: (_, _, child) => child!,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
              Icon(RemixIcons.edit_line, size: 16, color: tokens.ink),
              const SizedBox(width: 6),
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
    );

    final visitButton = Semantics(
      button: true,
      label: l10n.childDetailRecordVisitSemantics(childName),
      child: FTappable(
        key: const Key('child_detail_record_visit_button'),
        onPress: onVisit,
        builder: (_, _, child) => child!,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
              if (isFacilitiesLoading)
                SizedBox.square(
                  dimension: 14,
                  child: FCircularProgress(
                    style: .delta(iconStyle: .delta(color: tokens.onPrimary)),
                  ),
                )
              else
                Icon(
                  RemixIcons.stethoscope_line,
                  size: 16,
                  color: tokens.onPrimary,
                ),
              const SizedBox(width: 6),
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
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
        final stackActions = constraints.maxWidth < 430 || textScale >= 1.3;

        final titleRow = Row(
          children: [
            _BackIconButton(onPress: onBack),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n.childDetailTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTheme.displayTextStyle(
                  context,
                  fontSize: 18,
                  color: tokens.ink,
                ),
              ),
            ),
          ],
        );

        if (stackActions) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              titleRow,
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [editButton, visitButton],
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: titleRow),
            const SizedBox(width: 8),
            editButton,
            const SizedBox(width: 8),
            visitButton,
          ],
        );
      },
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
    final contraindicationCard = ChildContraindicationCard(
      key: const Key('contraindication_alert_banner'),
      notes: child.contraindicationNotes,
    );
    final guardianCard = GuardianCard(child: child);
    final immunizationCard = ImmunizationStatusCard(childId: child.id);
    final growthCard = GrowthMeasurementCard(child: child);
    final timelineCard = VisitTimelineCard(child: child);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDisabilityBanner(context),
        ResponsiveBuilder(
          compact: Column(
            key: const Key('child_detail_stacked_layout'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              demographicsCard,
              const SizedBox(height: 20),
              // Keep active clinical warnings immediately visible beneath demographics.
              contraindicationCard,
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
                    contraindicationCard,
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

  Widget _buildDisabilityBanner(BuildContext context) {
    final l10n = context.l10n;
    final hasDisability =
        child.disability != null && child.disability!.trim().isNotEmpty;

    if (!hasDisability) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: AppAlertBanner(
        key: const Key('disability_alert_banner'),
        tone: AppAlertTone.warning,
        icon: RemixIcons.error_warning_line,
        title: l10n.childDetailSpecialCare,
        message: child.disability!,
      ),
    );
  }
}
