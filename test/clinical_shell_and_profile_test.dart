import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:aldol/app/app.dart';
import 'package:forui/forui.dart';
import 'package:remixicon/remixicon.dart';
import 'package:aldol/app/theme.dart';
import 'package:aldol/core/database/database_executor.dart';
import 'package:aldol/core/errors/app_exception.dart';
import 'package:aldol/core/storage/token_storage.dart';
import 'package:aldol/core/theme/appearance_provider.dart';
import 'package:aldol/features/overdue/presentation/views/overdue_screen.dart';
import 'package:aldol/shared/models/user.dart';
import 'package:aldol/shared/repositories/auth_repository.dart';
import 'package:aldol/shared/repositories/children_repository.dart';
import 'package:aldol/shared/repositories/overdue_repository.dart';
import 'package:aldol/shared/widgets/status_badge.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_children_repository.dart';
import 'helpers/fake_overdue_repository.dart';
import 'helpers/fake_locale_storage.dart';
import 'helpers/fake_token_storage.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Clinical Theme & ClinicalStatusColors', () {
    testWidgets('lightTheme has ClinicalStatusColors extension registered', (
      tester,
    ) async {
      final theme = AppTheme.buildForui(ColorThemeId.sage);
      final statusColors = theme.extension<ClinicalStatusColors>();
      expect(statusColors, isNotNull);
      expect(statusColors.upToDate, isNotNull);
      expect(statusColors.overdue, isNotNull);
      expect(statusColors.dueSoon, isNotNull);
      expect(statusColors.draft, isNotNull);
      expect(statusColors.committed, isNotNull);
    });

    testWidgets('darkTheme has ClinicalStatusColors extension registered', (
      tester,
    ) async {
      final theme = AppTheme.buildForui(ColorThemeId.obsidian);
      expect(theme.colors.brightness, Brightness.dark);
      final statusColors = theme.extension<ClinicalStatusColors>();
      expect(statusColors, isNotNull);
      expect(statusColors.upToDate, isNotNull);
      expect(statusColors.overdue, isNotNull);
      expect(statusColors.dueSoon, isNotNull);
      expect(statusColors.draft, isNotNull);
      expect(statusColors.committed, isNotNull);
    });
    testWidgets('StatusBadge renders correctly with semantic colors', (
      tester,
    ) async {
      final foruiTheme = AppTheme.buildForui(ColorThemeId.sage);
      await tester.pumpWidget(
        MaterialApp(
          theme: foruiTheme.toApproximateMaterialTheme(),
          builder: (context, child) =>
              FTheme(data: foruiTheme, child: child ?? const SizedBox.shrink()),
          home: Scaffold(
            body: Column(
              children: [
                StatusBadge(
                  label: 'Up to Date',
                  type: StatusBadgeType.upToDate,
                  icon: Icons.check_circle_rounded,
                ),
                StatusBadge(
                  label: 'Overdue',
                  type: StatusBadgeType.overdue,
                  icon: Icons.error_rounded,
                ),
                StatusBadge(
                  label: 'COMMITTED',
                  type: StatusBadgeType.committed,
                ),
                StatusBadge.fromStatus('COMMITTED'),
                StatusBadge.fromStatus('UNCOMMITTED'),
                StatusBadge.fromStatus('draft'),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Up to Date'), findsOneWidget);
      expect(find.text('Overdue'), findsOneWidget);
      expect(find.text('COMMITTED'), findsNWidgets(2));
      expect(find.text('UNCOMMITTED'), findsOneWidget);
      expect(find.text('DRAFT'), findsOneWidget);
    });
  });

  group('Cold-start Session & bootError Splash Screen', () {
    testWidgets(
      'Transient bootError shows Connection Failed and offers Retry and Sign Out',
      (tester) async {
        final tokenStorage = FakeTokenStorage(accessToken: 'initial_token');
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          shouldFailStartup: true,
          startupException: const AppException('Unable to connect to server'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Verify Splash screen with localized bootError details
        expect(find.text('Connection Failed'), findsOneWidget);
        expect(
          find.text('Something went wrong. Please try again.'),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);
        expect(find.text('Sign Out'), findsOneWidget);

        // Verify tapping Retry re-attempts startup check
        authRepository.shouldFailStartup = false;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();

        // Successfully transitioned to authenticated Home Dashboard
        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Tapping Sign Out from bootError clears session and navigates to login',
      (tester) async {
        final tokenStorage = FakeTokenStorage(accessToken: 'initial_token');
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          shouldFailStartup: true,
          startupException: const AppException('Offline error'),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Tap Sign Out
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        // Navigated to Login page and token cleared
        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
        expect(await tokenStorage.getToken(), isNull);
      },
    );
  });

  group('LoginPage Access Restriction Banner', () {
    testWidgets(
      'Surfaces access-restricted message when Guardian or inactive user tries to login',
      (tester) async {
        final tokenStorage = FakeTokenStorage();
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: const CurrentUser(
            id: 'usr_guardian',
            name: 'Guardian User',
            email: 'guardian@aldol.local',
            role: UserRole.guardian,
            status: UserStatus.active,
          ),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );

        await tester.pumpAndSettle();

        final textFields = find.byType(EditableText);
        await tester.enterText(textFields.at(0), 'guardian@aldol.local');
        await tester.enterText(textFields.at(1), 'password123');
        await tester.tap(find.text('Sign In'));
        await tester.pumpAndSettle();

        // Verifies forbidden error banner is rendered
        expect(
          find.text('You do not have permission to perform this action.'),
          findsOneWidget,
        );
      },
    );
  });

  group('Profile Screen & Facility Cards', () {
    testWidgets(
      'Renders staff dossier, 3-column strip, facility cards, and handles sign out',
      (tester) async {
        final tokenStorage = FakeTokenStorage(accessToken: 'valid_token');
        const testUser = CurrentUser(
          id: 'usr_staff_1',
          name: 'Siti Aminah',
          email: 'siti.aminah@puskesmas.go.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [
            AssignedFacility(
              id: 'fac_1',
              name: 'Posyandu Mawar 1',
              type: FacilityType.posyandu,
              code: 'POS-001',
              address: 'Jl. Merdeka No. 12',
              wilayah: FacilityWilayahSummary(
                id: 'wil_1',
                code: '32.01.01.2001',
                name: 'Kelurahan Sukajaya',
              ),
            ),
          ],
        );

        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testUser,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );

        await tester.pumpAndSettle();

        // Navigate to Profile tab
        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();

        // Verify user information and 3-column summary strip
        expect(find.text('Siti Aminah'), findsOneWidget);
        expect(find.text('siti.aminah@puskesmas.go.id'), findsOneWidget);
        expect(find.text('Facilities'), findsOneWidget);
        expect(find.text('1/1'), findsOneWidget);
        expect(find.text('Role'), findsOneWidget);
        expect(find.text('STAFF'), findsOneWidget);
        expect(find.text('Theme'), findsOneWidget);
        expect(find.text('Sage'), findsOneWidget);

        // Verify facility section header & dossier card
        expect(find.text('Assigned Facilities'), findsOneWidget);
        expect(find.text('1 unit'), findsOneWidget);
        expect(find.text('POS-001'), findsOneWidget);
        expect(find.text('Active'), findsOneWidget);
        expect(find.text('Posyandu Mawar 1'), findsOneWidget);
        expect(find.text('Posyandu'), findsOneWidget);
        expect(
          find.text('Kelurahan Sukajaya · Jl. Merdeka No. 12'),
          findsOneWidget,
        );

        // Verify Sign Out from Profile page
        await tester.tap(find.text('Sign Out'));
        await tester.pumpAndSettle();

        expect(find.text('Welcome back,\nClinician.'), findsOneWidget);
        expect(await tokenStorage.getToken(), isNull);
      },
    );

    testWidgets(
      'ProfilePage uses Forui components with zero Material UI widgets',
      (tester) async {
        final tokenStorage = FakeTokenStorage(accessToken: 'valid_token');
        const testUser = CurrentUser(
          id: 'usr_staff_1',
          name: 'Siti Aminah',
          email: 'siti.aminah@puskesmas.go.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [
            AssignedFacility(
              id: 'fac_1',
              name: 'Posyandu Mawar 1',
              type: FacilityType.posyandu,
            ),
          ],
        );
        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testUser,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();

        expect(find.byType(FScaffold), findsWidgets);
        expect(find.byKey(const Key('profile_theme_switch')), findsOneWidget);
        expect(find.byType(FButton), findsOneWidget);
        expect(find.byType(Scaffold), findsNothing);
        expect(find.byType(Switch), findsNothing);
      },
    );

    testWidgets(
      'Renders empty facilities callout notice when staff has zero facilities assigned',
      (tester) async {
        final tokenStorage = FakeTokenStorage(accessToken: 'valid_token');
        const testUser = CurrentUser(
          id: 'usr_staff_no_fac',
          name: 'New Staff Member',
          email: 'newbie@puskesmas.go.id',
          role: UserRole.staff,
          status: UserStatus.active,
          facilities: [],
        );

        final authRepository = FakeAuthRepository(
          tokenStorage: tokenStorage,
          currentUser: testUser,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              fakeLocaleStorageOverride,
              databaseExecutorProvider.overrideWithValue(
                NativeDatabase.memory(),
              ),
              tokenStorageProvider.overrideWithValue(tokenStorage),
              authRepositoryProvider.overrideWithValue(authRepository),
              childrenRepositoryProvider.overrideWithValue(
                FakeChildrenRepository(),
              ),
              overdueRepositoryProvider.overrideWithValue(
                FakeOverdueRepository(),
              ),
            ],
            child: const MyApp(),
          ),
        );

        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(RemixIcons.user_3_line));
        await tester.pumpAndSettle();
        expect(find.text('0/0'), findsOneWidget);
        expect(find.text('0 units'), findsOneWidget);
        expect(
          find.text(
            'No facilities assigned yet. Please contact an administrator to assign a Posyandu or Puskesmas.',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('Renders wilayah cleanly when address is null', (tester) async {
      final tokenStorage = FakeTokenStorage(accessToken: 'valid_token');
      const testUser = CurrentUser(
        id: 'usr_staff_wilayah_no_code',
        name: 'Budi Santoso',
        email: 'budi@puskesmas.go.id',
        role: UserRole.staff,
        status: UserStatus.active,
        facilities: [
          AssignedFacility(
            id: 'fac_1',
            name: 'Puskesmas Cilandak',
            type: FacilityType.puskesmas,
            active: false,
            wilayah: FacilityWilayahSummary(
              id: 'wil_1',
              name: 'Kecamatan Cilandak',
              code: '',
            ),
          ),
        ],
      );

      final authRepository = FakeAuthRepository(
        tokenStorage: tokenStorage,
        currentUser: testUser,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepository),
            childrenRepositoryProvider.overrideWithValue(
              FakeChildrenRepository(),
            ),
            overdueRepositoryProvider.overrideWithValue(
              FakeOverdueRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(RemixIcons.user_3_line));
      await tester.pumpAndSettle();

      expect(find.text('0/1'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Puskesmas'), findsOneWidget);
      expect(find.text('Kecamatan Cilandak'), findsOneWidget);
      expect(find.textContaining('(null)'), findsNothing);
    });

    testWidgets('Toggles dark and light theme via Profile switch', (
      tester,
    ) async {
      final tokenStorage = FakeTokenStorage(accessToken: 'valid_token');
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepository),
            childrenRepositoryProvider.overrideWithValue(
              FakeChildrenRepository(),
            ),
            overdueRepositoryProvider.overrideWithValue(
              FakeOverdueRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(RemixIcons.user_3_line));
      await tester.pumpAndSettle();

      final switchFinder = find.byKey(const Key('profile_theme_switch'));
      expect(switchFinder, findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Sage'), findsOneWidget);

      final container = ProviderScope.containerOf(tester.element(switchFinder));
      expect(container.read(appearanceProvider).colorTheme, ColorThemeId.sage);
      expect(container.read(appearanceProvider).isDark, isFalse);

      await tester.ensureVisible(switchFinder);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(
        container.read(appearanceProvider).colorTheme,
        ColorThemeId.obsidian,
      );
      expect(container.read(appearanceProvider).isDark, isTrue);
      expect(find.text('Obsidian'), findsOneWidget);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(container.read(appearanceProvider).colorTheme, ColorThemeId.sage);
      expect(container.read(appearanceProvider).isDark, isFalse);
      expect(find.text('Sage'), findsOneWidget);
    });
  });

  group('Adaptive Shell 5-destination rendering across breakpoints', () {
    Future<void> pumpShell(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tokenStorage = FakeTokenStorage(accessToken: 'token');
      final authRepository = FakeAuthRepository(tokenStorage: tokenStorage);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fakeLocaleStorageOverride,
            databaseExecutorProvider.overrideWithValue(NativeDatabase.memory()),
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepository),
            childrenRepositoryProvider.overrideWithValue(
              FakeChildrenRepository(),
            ),
            overdueRepositoryProvider.overrideWithValue(
              FakeOverdueRepository(),
            ),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'At 400px (compact): compact floating dock shows 5 destinations',
      (tester) async {
        await pumpShell(tester, 400);

        final dockFinder = find.byKey(const Key('compact_floating_dock'));
        expect(dockFinder, findsOneWidget);
        expect(find.byType(FSidebar), findsNothing);

        expect(
          find.descendant(
            of: dockFinder,
            matching: find.bySemanticsLabel('Dashboard'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dockFinder,
            matching: find.bySemanticsLabel('Scanner'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dockFinder,
            matching: find.byIcon(RemixIcons.qr_code_line),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dockFinder,
            matching: find.bySemanticsLabel('Children'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dockFinder,
            matching: find.bySemanticsLabel(RegExp(r'^Overdue')),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dockFinder,
            matching: find.bySemanticsLabel('Profile'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('At 700px (medium): FSidebar shows 5 destinations', (
      tester,
    ) async {
      await pumpShell(tester, 700);

      expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
      expect(find.byType(FSidebar), findsOneWidget);

      expect(find.byType(FSidebarItem), findsNWidgets(5));
    });

    testWidgets('At 1000px (expanded): FSidebar shows 5 destinations', (
      tester,
    ) async {
      await pumpShell(tester, 1000);

      expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
      expect(find.byType(FSidebar), findsOneWidget);

      expect(find.byType(FSidebarItem), findsNWidgets(5));
    });

    testWidgets('At 1400px (large): FSidebar shows 5 destinations', (
      tester,
    ) async {
      await pumpShell(tester, 1400);

      expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
      expect(find.byType(FSidebar), findsOneWidget);

      expect(find.byType(FSidebarItem), findsNWidgets(5));
    });

    testWidgets('Navigates across all 5 destinations cleanly', (tester) async {
      await pumpShell(tester, 400);

      // 1. Dashboard
      expect(
        find.byKey(const Key('home_user_header_profile_tap')),
        findsOneWidget,
      );

      // 2. Scanner
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel('Scanner'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Barcode / QR Lookup'), findsOneWidget);

      // 3. Children
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel('Children'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('register_child_button')), findsOneWidget);
      // 4. Overdue
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel(RegExp(r'^Overdue')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(OverdueScreen), findsOneWidget);

      // 5. Profile
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel('Profile'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test Staff'), findsOneWidget);

      // Back to Dashboard
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel('Dashboard'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('home_user_header_profile_tap')),
        findsOneWidget,
      );
    });
  });
}
