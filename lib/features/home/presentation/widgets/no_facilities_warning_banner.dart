import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/app_alert_banner.dart';

/// Warning banner displayed when an authenticated Staff user has 0 assigned health facilities.
class NoFacilitiesWarningBanner extends StatelessWidget {
  const NoFacilitiesWarningBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppAlertBanner(
      key: Key('no_facilities_banner'),
      tone: AppAlertTone.warning,
      title: 'No Assigned Facilities',
      message: 'No assigned facilities. Please contact an administrator to assign a facility to your account.',
    );
  }
}
