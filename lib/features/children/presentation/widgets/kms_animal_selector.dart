import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:forui/forui.dart';

import '../../../../app/theme.dart';
import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/app_surface_card.dart';

enum KmsAnimal {
  tiger,
  elephant,
  panda,
  lion;

  String get asset => 'assets/images/kms/$name.svg';

  String label(AppLocalizations l10n) => switch (this) {
    tiger => l10n.kmsTiger,
    elephant => l10n.kmsElephant,
    panda => l10n.kmsPanda,
    lion => l10n.kmsLion,
  };

  (Color, Color) colors(AppVisualTokens tokens) => switch (this) {
    tiger => (tokens.ochreSoft, tokens.warnText),
    elephant => (tokens.skySoft, tokens.skyText),
    panda => (tokens.primarySoft, tokens.primarySoftText),
    lion => (tokens.coralSoft, tokens.crimson),
  };
}

class KmsAnimalSelector extends StatelessWidget {
  const KmsAnimalSelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final KmsAnimal selected;
  final ValueChanged<KmsAnimal> onChanged;

  @override
  Widget build(BuildContext context) {
    final tokens = context.visualTokens;
    final label = context.theme.typography.body.xs;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Leave room for translated labels at larger accessibility text sizes.
        final minWidth =
            MediaQuery.textScalerOf(context).scale(label.fontSize!) * 6;
        final columns = constraints.maxWidth >= minWidth * 4 + 18 ? 4 : 2;
        final width = (constraints.maxWidth - (columns - 1) * 6) / columns;
        return Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final option in KmsAnimal.values)
              SizedBox(
                width: width,
                child: Semantics(
                  selected: option == selected,
                  inMutuallyExclusiveGroup: true,
                  child: AppSurfaceCard(
                    onTap: () => onChanged(option),
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    borderRadius: tokens.buttonRadius,
                    color: option == selected ? tokens.primary : tokens.surface,
                    borderColor: option == selected
                        ? tokens.ink
                        : tokens.borderColor,
                    child: Column(
                      spacing: 4,
                      children: [
                        SvgPicture.asset(
                          option.asset,
                          width: 46,
                          excludeFromSemantics: true,
                        ),
                        Text(
                          option.label(context.l10n),
                          textAlign: TextAlign.center,
                          style: label.copyWith(
                            fontWeight: FontWeight.w600,
                            color: option == selected
                                ? tokens.onPrimary
                                : tokens.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
