import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

import '../../../../app/forui_wrapper.dart';
import '../../../../shared/models/child_guardian.dart';
import '../../../../shared/models/overdue.dart';
import '../../../../shared/widgets/home_overdue_card.dart';
import 'overdue_pagination_controls.dart';
import 'overdue_table_row.dart';

Widget _overduePreviewWrapper(Widget child, {double maxWidth = 800}) {
  return ForuiWrapper(
    child: FScaffold(
      childPad: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: child,
          ),
        ),
      ),
    ),
  );
}

final _previewOverdueChild = OverdueChild(
  id: 'ov_preview_1',
  name: 'Muhammad Rizky Pratama',
  medicalRecordId: 'IMN-2024-00042',
  facilityId: 'fac_posyandu_1',
  facilityName: 'Posyandu Mawar',
  wilayahId: 'wil_kabobona',
  wilayahName: 'Desa Kabobona',
  dateOfBirth: DateTime.now().subtract(const Duration(days: 365)),
  sex: ChildSex.male,
  daysOverdue: 45,
  guardians: const [
    OverdueGuardian(
      id: 'g_preview_1',
      name: 'Siti Rahma',
      phone: '+6281234567890',
      relationship: 'Mother',
    ),
  ],
  overdueDoses: [
    OverdueChildDose(
      vaccineName: 'Polio (bOPV)',
      doseNumber: 2,
      dueDate: DateTime.now().subtract(const Duration(days: 45)),
      recommendedAgeMonths: 2,
      daysOverdue: 45,
    ),
    OverdueChildDose(
      vaccineName: 'DPT-HB-Hib',
      doseNumber: 1,
      dueDate: DateTime.now().subtract(const Duration(days: 45)),
      recommendedAgeMonths: 2,
      daysOverdue: 45,
    ),
  ],
);

@Preview(name: 'Overdue Card Mobile', group: 'Overdue Outreach')
Widget overdueCardPreview() => _overduePreviewWrapper(
  HomeOverdueCard(
    child: _previewOverdueChild,
    lastVisit: _previewOverdueChild.lastVisitDate,
    onDetail: () {},
    onRecordVisit: () {},
  ),
  maxWidth: 450,
);

@Preview(name: 'Overdue Table Row Desktop', group: 'Overdue Outreach')
Widget overdueTableRowPreview() => _overduePreviewWrapper(
  OverdueTableRow(
    child: _previewOverdueChild,
    onTap: () {},
    onRecordVisit: () {},
  ),
  maxWidth: 1100,
);

@Preview(name: 'Overdue Pagination Controls', group: 'Overdue Outreach')
Widget overduePaginationPreview() => _overduePreviewWrapper(
  OverduePaginationControls(
    currentPage: 2,
    totalPages: 5,
    totalItems: 68,
    pageSize: 15,
    onPageSelected: (_) {},
    onPageSizeChanged: (_) {},
  ),
  maxWidth: 600,
);
