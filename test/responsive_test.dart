import 'package:drift/native.dart';
import 'package:my_app/core/database/database_executor.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_app/shared/repositories/children_repository.dart';
import 'package:my_app/shared/repositories/overdue_repository.dart';

import 'helpers/fake_children_repository.dart';
import 'helpers/fake_overdue_repository.dart';

import 'package:my_app/shared/repositories/auth_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_token_storage.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/app.dart';
import 'package:forui/forui.dart';
import 'package:my_app/core/utils/breakpoints.dart';
import 'package:my_app/shared/widgets/adaptive_grid.dart';
import 'package:my_app/shared/widgets/content_constraint.dart';

import 'helpers/fake_locale_storage.dart';

import 'package:my_app/shared/widgets/responsive_builder.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Responsive Breakpoints & WindowSize', () {
    test('getWindowSize maps widths accurately', () {
      expect(getWindowSize(320), WindowSize.compact);
      expect(getWindowSize(599), WindowSize.compact);
      expect(getWindowSize(600), WindowSize.medium);
      expect(getWindowSize(839), WindowSize.medium);
      expect(getWindowSize(840), WindowSize.expanded);
      expect(getWindowSize(1199), WindowSize.expanded);
      expect(getWindowSize(1200), WindowSize.large);
      expect(getWindowSize(1599), WindowSize.large);
      expect(getWindowSize(1600), WindowSize.extraLarge);
      expect(getWindowSize(2560), WindowSize.extraLarge);
    });

    test('AdaptiveGrid returns correct column counts', () {
      expect(AdaptiveGrid.columnCount(WindowSize.compact), 1);
      expect(AdaptiveGrid.columnCount(WindowSize.medium), 2);
      expect(AdaptiveGrid.columnCount(WindowSize.expanded), 3);
      expect(AdaptiveGrid.columnCount(WindowSize.large), 4);
      expect(AdaptiveGrid.columnCount(WindowSize.extraLarge), 4);
    });
  });

  group('Responsive Helpers Widgets', () {
    testWidgets(
      'ResponsiveBuilder renders appropriate widget for given width',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 500,
                  child: ResponsiveBuilder(
                    compact: Text('Compact Layout'),
                    medium: Text('Medium Layout'),
                    expanded: Text('Expanded Layout'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Compact Layout'), findsOneWidget);
        expect(find.text('Medium Layout'), findsNothing);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 700,
                  child: ResponsiveBuilder(
                    compact: Text('Compact Layout'),
                    medium: Text('Medium Layout'),
                    expanded: Text('Expanded Layout'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Medium Layout'), findsOneWidget);

        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 1000,
                  child: ResponsiveBuilder(
                    compact: Text('Compact Layout'),
                    medium: Text('Medium Layout'),
                    expanded: Text('Expanded Layout'),
                  ),
                ),
              ),
            ),
          ),
        );
        expect(find.text('Expanded Layout'), findsOneWidget);
      },
    );

    testWidgets('ResponsiveBuilder fallback cascade works correctly', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 1000,
              child: ResponsiveBuilder(compact: const Text('Compact Only')),
            ),
          ),
        ),
      );
      // Falls back to compact when medium and expanded are omitted
      expect(find.text('Compact Only'), findsOneWidget);
    });

    testWidgets(
      'ContentConstraint constrains child width and applies responsive padding',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ContentConstraint(
                maxWidth: 400,
                child: Container(key: const ValueKey('child')),
              ),
            ),
          ),
        );
        final constrainedBox = tester.widget<ConstrainedBox>(
          find
              .ancestor(
                of: find.byKey(const ValueKey('child')),
                matching: find.byType(ConstrainedBox),
              )
              .first,
        );
        expect(constrainedBox.constraints.maxWidth, 400);
      },
    );
  });

  group('Adaptive AppShell & Navigation at Breakpoint Widths', () {
    // Helper to launch authenticated app
    Future<void> pumpAuthenticatedApp(WidgetTester tester, double width) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final tokenStorage = FakeTokenStorage(
        accessToken: 'mock_access',
        refreshToken: 'mock_refresh',
      );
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
      'At 400px (compact): shows FBottomNavigationBar, hides FSidebar, renders Dashboard',
      (tester) async {
        await pumpAuthenticatedApp(tester, 400);

        // Verify compact floating dock is present
        expect(find.byKey(const Key('compact_floating_dock')), findsOneWidget);
        expect(find.byType(FSidebar), findsNothing);

        // Verify Dashboard content rendered
        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
        expect(find.byKey(const Key('kpi_overdue_children')), findsOneWidget);
        expect(
          find.byKey(const Key('kpi_assigned_facilities')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'At 700px (medium): shows unextended FSidebar, hides FBottomNavigationBar, renders Dashboard',
      (tester) async {
        await pumpAuthenticatedApp(tester, 700);

        expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
        expect(find.byType(FSidebar), findsOneWidget);

        expect(find.byType(FSidebarItem), findsNWidgets(5));

        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
      },
    );

    testWidgets(
      'At 1000px (expanded): shows extended FSidebar, renders Dashboard side-by-side',
      (tester) async {
        await pumpAuthenticatedApp(tester, 1000);

        expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
        expect(find.byType(FSidebar), findsOneWidget);

        expect(find.byType(FSidebarItem), findsNWidgets(5));

        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
      },
    );

    testWidgets(
      'At 1400px (large): shows extended FSidebar, renders Dashboard',
      (tester) async {
        await pumpAuthenticatedApp(tester, 1400);

        expect(find.byKey(const Key('compact_floating_dock')), findsNothing);
        expect(find.byType(FSidebar), findsOneWidget);

        expect(find.byType(FSidebarItem), findsNWidgets(5));

        expect(
          find.byKey(const Key('home_user_header_profile_tap')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('kpi_total_children')), findsOneWidget);
      },
    );
    testWidgets('Tabs switch and preserve state between Home and Profile', (
      tester,
    ) async {
      await pumpAuthenticatedApp(tester, 400);

      // Verify initially on Home
      expect(
        find.byKey(const Key('home_user_header_profile_tap')),
        findsOneWidget,
      );

      // Switch to Profile tab
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('compact_floating_dock')),
          matching: find.bySemanticsLabel('Profile'),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Profile page
      expect(find.text('Test Staff'), findsOneWidget);
      expect(find.text('staff@vidi-vaxly.local'), findsOneWidget);
      expect(find.text('STAFF'), findsOneWidget);
      expect(find.text('Puskesmas Test'), findsOneWidget);

      // Switch back to Home tab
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
