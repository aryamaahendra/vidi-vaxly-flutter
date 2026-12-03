import 'package:material_ui/material_ui.dart';
import 'package:flutter/widget_previews.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../shared/models/facility.dart';
import '../../../../shared/models/user.dart';
import '../../../../shared/providers/reference_providers.dart';
import 'children_filter_bar.dart';
import 'children_pagination_controls.dart';

Widget _childrenPreviewWrapper(Widget child, {double maxWidth = 800}) {
  return ProviderScope(
    overrides: [
      myFacilitiesProvider.overrideWith(
        (ref) async => const [
          Facility(
            id: 'fac_1',
            name: 'Puskesmas Dolo',
            type: FacilityType.puskesmas,
            wilayahId: 'wil_1',
            active: true,
          ),
          Facility(
            id: 'fac_2',
            name: 'Posyandu Mawar',
            type: FacilityType.posyandu,
            wilayahId: 'wil_2',
            active: true,
          ),
        ],
      ),
    ],
    child: MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    ),
  );
}

// =============================================================================
// Search & Filter (Finalized F2 · Bottom-Sheet Studio)
// =============================================================================

@Preview(name: 'Children Filter Bar (Bottom-Sheet Studio)', group: 'Children')
Widget childrenFilterBarPreview() => _childrenPreviewWrapper(
  ChildrenFilterBar(searchController: TextEditingController(), totalCount: 48),
);

// =============================================================================
// Pagination Controls (Footer Split Stepper)
// =============================================================================

@Preview(name: 'Children Pagination Controls (Footer Split)', group: 'Children')
Widget childrenPaginationControlsPreview() => _childrenPreviewWrapper(
  ChildrenPaginationControls(
    currentPage: 2,
    totalPages: 5,
    totalItems: 72,
    pageSize: 15,
    onPageSelected: (_) {},
    onPageSizeChanged: (_) {},
  ),
);
