import 'package:flutter/widgets.dart';

import '../../../../core/l10n/l10n_extensions.dart';
import '../../../../shared/widgets/app_alert_banner.dart';

/// Warning banner displayed when an authenticated Staff user has 0 assigned health facilities.
class NoFacilitiesWarningBanner extends StatelessWidget {
  const NoFacilitiesWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppAlertBanner(
      key: const Key('no_facilities_banner'),
      tone: AppAlertTone.warning,
      title: l10n.profileNoFacilitiesTitle,
      message: l10n.homeNoFacilitiesMessage,
    );
  }
}
