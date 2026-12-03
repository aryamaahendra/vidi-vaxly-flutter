import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_app/features/home/presentation/widgets/home_user_header.dart';
import 'package:my_app/shared/models/user.dart';
import 'package:my_app/shared/widgets/initials_avatar.dart';

import '../../../../helpers/forui_test_wrapper.dart';

void main() {
  const singleFacilityUser = CurrentUser(
    id: 'user-1',
    name: 'Bidan Siti',
    email: 'siti@posyandu.id',
    role: UserRole.staff,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
      ),
    ],
  );

  const multiFacilityUser = CurrentUser(
    id: 'user-2',
    name: 'Bidan Sari',
    email: 'sari@posyandu.id',
    role: UserRole.admin,
    status: UserStatus.active,
    facilities: [
      AssignedFacility(
        id: 'fac-1',
        name: 'Posyandu Melati',
        type: FacilityType.posyandu,
      ),
      AssignedFacility(
        id: 'fac-2',
        name: 'Puskesmas Kecamatan',
        type: FacilityType.puskesmas,
      ),
    ],
  );

  Widget buildSubject({
    CurrentUser? user = singleFacilityUser,
    VoidCallback? onRefresh,
    VoidCallback? onProfileTap,
  }) {
    return ForuiTestWrapper(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: HomeUserHeader(
          user: user,
          onRefresh: onRefresh ?? () {},
          onProfileTap: onProfileTap ?? () {},
        ),
      ),
    );
  }

  group('HomeUserHeader', () {
    testWidgets('renders avatar, greeting, role, single facility, no email', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(user: singleFacilityUser));

      expect(find.byType(InitialsAvatar), findsOneWidget);
      expect(find.text('Hi, Bidan Siti'), findsOneWidget);
      expect(find.text('Staff · Posyandu Melati'), findsOneWidget);
      expect(find.text('siti@posyandu.id'), findsNothing);
      expect(find.byKey(const Key('dashboard_refresh_button')), findsOneWidget);
    });

    testWidgets('renders facility count when user has multiple facilities', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject(user: multiFacilityUser));

      expect(find.text('Hi, Bidan Sari'), findsOneWidget);
      expect(find.text('Admin · 2 Facilities'), findsOneWidget);
      expect(find.text('sari@posyandu.id'), findsNothing);
    });

    testWidgets('triggers onProfileTap and onRefresh', (tester) async {
      var refreshed = false;
      var profileTapped = false;

      await tester.pumpWidget(
        buildSubject(
          onRefresh: () => refreshed = true,
          onProfileTap: () => profileTapped = true,
        ),
      );

      await tester.tap(find.byKey(const Key('home_user_header_profile_tap')));
      await tester.pumpAndSettle();
      expect(profileTapped, isTrue);

      await tester.tap(find.byKey(const Key('dashboard_refresh_button')));
      await tester.pumpAndSettle();
      expect(refreshed, isTrue);
    });

    testWidgets('handles null user gracefully', (tester) async {
      await tester.pumpWidget(buildSubject(user: null));

      expect(find.byType(InitialsAvatar), findsOneWidget);
      expect(find.text('Hi, Field Staff'), findsOneWidget);
      expect(find.text('Staff · No facility assigned'), findsOneWidget);
    });
  });
}
