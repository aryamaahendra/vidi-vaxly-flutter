import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../core/l10n/localized_text.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../shared/l10n/enum_localizer.dart';
import '../../../../shared/models/child_detail.dart';
import '../../../../shared/widgets/app_surface_card.dart';
import '../providers/children_providers.dart';
import 'kms_animal_selector.dart';

class KmsCardDesign extends StatelessWidget {
  const KmsCardDesign({
    super.key,
    required this.child,
    required this.animal,
    required this.animalPending,
    required this.qrPending,
  });

  final Key animalPending;
  final Key qrPending;

  final ChildDetail child;
  final KmsAnimal animal;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final (background, foreground) = animal.colors(tokens);
    return AppSurfaceCard(
      color: Color.alphaBlend(background, tokens.surface),
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: Text(
                    child.name,
                    style: AppTheme.displayTextStyle(
                      context,
                      color: foreground,
                      fontWeight: FontWeight.w700,
                      fontSize:
                          context.theme.typography.body.lg.fontSize! * 1.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SvgPicture.asset(
                  animal.asset,
                  key: ValueKey(animal),
                  placeholderBuilder: (_) =>
                      SizedBox.shrink(key: animalPending),
                  errorBuilder: (_, _, _) =>
                      SizedBox.shrink(key: animalPending),
                  width: (constraints.maxWidth * .4).clamp(0, 152),
                  excludeFromSemantics: true,
                ),
              ],
            ),
          ),
          AppSurfaceCard(
            borderRadius: tokens.inputRadius,
            padding: const EdgeInsets.all(10),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final details = _Details(child: child);
                final code = _QrPanel(child: child, pending: qrPending);
                // A wide screen may still put the card in a narrow sidebar.
                if (constraints.maxWidth <
                    132 + MediaQuery.textScalerOf(context).scale(126)) {
                  return Column(spacing: 12, children: [details, code]);
                }
                return Row(
                  spacing: 12,
                  children: [
                    Expanded(child: details),
                    code,
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.child});
  final ChildDetail child;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final guardian = child.guardians.firstOrNull;
    final extraGuardians = child.guardians.length > 1
        ? ' (${l10n.kmsAdditionalGuardians(child.guardians.length - 1)})'
        : '';
    final fields = [
      if (child.placeOfBirth?.trim().isNotEmpty ?? false)
        (l10n.childDemoPlaceOfBirth, child.placeOfBirth!),
      (l10n.childDemoDateOfBirth, formatUtcDate(child.dateOfBirth, l10n: l10n)),
      (l10n.childrenColSex, child.sex.localizedLabel(l10n)),
      (
        l10n.relationshipGuardian,
        guardian == null
            ? '—'
            : '${guardian.name} (${guardian.relationshipType.localizedLabel(l10n)})$extraGuardians',
      ),
      (l10n.kmsRegion, child.wilayah.name),
    ];
    final body = context.theme.typography.body;
    final tokens = context.visualTokens;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final twoColumns = width >= MediaQuery.textScalerOf(context).scale(240);
        return SizedBox(
          width: width,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (label, value) in fields)
                SizedBox(
                  width: twoColumns && label != l10n.kmsRegion
                      ? (width - 8) / 2
                      : width,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: body.xs.copyWith(color: tokens.inkMuted),
                      ),
                      Text(
                        value,
                        style: label == l10n.childDemoDateOfBirth
                            ? AppTheme.monoTextStyle(
                                context,
                                fontSize: body.sm.fontSize,
                                fontWeight: FontWeight.w600,
                                color: tokens.ink,
                              )
                            : body.sm.copyWith(
                                color: tokens.ink,
                                fontWeight: FontWeight.w700,
                              ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _QrPanel extends ConsumerWidget {
  const _QrPanel({required this.child, required this.pending});
  final Key pending;
  final ChildDetail child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = childQrCodeSvgProvider(child.id);
    final qr = ref.watch(provider);
    final tokens = context.visualTokens;
    final l10n = context.l10n;
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          qr.when(
            data: (svg) => Container(
              // Keep a light quiet zone around the code even in dark mode.
              color: AppVisualTokens.resolve(ColorThemeId.sage).surface,
              padding: const EdgeInsets.all(6),
              child: SvgPicture.string(
                svg,
                key: const Key('kms_qr_svg'),
                placeholderBuilder: (_) => SizedBox.shrink(key: pending),
                errorBuilder: (_, _, _) =>
                    Text(l10n.kmsQrUnavailable, key: pending),
                width: 108,
                height: 108,
                semanticsLabel: l10n.kmsQrCodeHeader,
              ),
            ),
            loading: () => const SizedBox.square(
              dimension: 120,
              child: Center(child: FCircularProgress()),
            ),
            error: (_, _) => Column(
              children: [
                Text(
                  l10n.kmsQrUnavailable,
                  textAlign: TextAlign.center,
                  style: context.theme.typography.body.xs.copyWith(
                    color: tokens.crimson,
                  ),
                ),
                FTappable(
                  onPress: () => ref.invalidate(provider),
                  builder: (_, _, child) => child!,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: 48,
                      minWidth: 48,
                    ),
                    child: Center(
                      child: Text(
                        l10n.commonRetry,
                        style: context.theme.typography.body.sm.copyWith(
                          color: tokens.tealDeep,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Semantics(
            label: l10n.kmsCopyMrid,
            child: FTappable(
              key: const Key('copy_mrid_button'),
              onPress: () {
                Clipboard.setData(ClipboardData(text: child.medicalRecordId));
                showFToast(
                  context: context,
                  title: LocalizedText((l10n) => l10n.kmsCopiedMrid),
                  duration: const Duration(seconds: 2),
                );
              },
              builder: (_, _, child) => child!,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        child.medicalRecordId,
                        key: const Key('kms_child_mrid'),
                        textAlign: TextAlign.center,
                        style: AppTheme.monoTextStyle(
                          context,
                          fontSize: context.theme.typography.body.xs.fontSize,
                          color: tokens.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        RemixIcons.file_copy_line,
                        size: 14,
                        color: tokens.inkMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
