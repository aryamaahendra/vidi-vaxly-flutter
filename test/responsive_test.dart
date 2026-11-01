import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:my_app/core/storage/token_storage.dart';
import 'package:my_app/shared/repositories/auth_repository.dart';

import 'helpers/fake_auth_repository.dart';
import 'helpers/fake_token_storage.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:my_app/app/app.dart';
import 'package:my_app/core/utils/breakpoints.dart';
import 'package:my_app/shared/widgets/adaptive_grid.dart';
import 'package:my_app/shared/widgets/content_constraint.dart';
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
            tokenStorageProvider.overrideWithValue(tokenStorage),
            authRepositoryProvider.overrideWithValue(authRepository),
          ],
          child: const MyApp(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'At 400px (compact): shows NavigationBar, hides NavigationRail, 1 grid column',
      (tester) async {
        await pumpAuthenticatedApp(tester, 400);

        // Verify bottom NavigationBar is present
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);

        // Verify home content and grid column count
        expect(find.text('Layout: COMPACT (1 column)'), findsOneWidget);
        final gridView = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, 1);
      },
    );

    testWidgets(
      'At 700px (medium): shows unextended NavigationRail, hides NavigationBar, 2 grid columns',
      (tester) async {
        await pumpAuthenticatedApp(tester, 700);

        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(NavigationRail), findsOneWidget);

        final navRail = tester.widget<NavigationRail>(
          find.byType(NavigationRail),
        );
        expect(navRail.extended, isFalse);
        expect(navRail.labelType, NavigationRailLabelType.selected);

        expect(find.text('Layout: MEDIUM (2 columns)'), findsOneWidget);
        final gridView = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, 2);
      },
    );

    testWidgets(
      'At 1000px (expanded): shows extended NavigationRail, 3 grid columns',
      (tester) async {
        await pumpAuthenticatedApp(tester, 1000);

        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(NavigationRail), findsOneWidget);

        final navRail = tester.widget<NavigationRail>(
          find.byType(NavigationRail),
        );
        expect(navRail.extended, isTrue);

        expect(find.text('Layout: EXPANDED (3 columns)'), findsOneWidget);
        final gridView = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, 3);
      },
    );

    testWidgets(
      'At 1400px (large): shows extended NavigationRail, 4 grid columns',
      (tester) async {
        await pumpAuthenticatedApp(tester, 1400);

        expect(find.byType(NavigationBar), findsNothing);
        expect(find.byType(NavigationRail), findsOneWidget);

        final navRail = tester.widget<NavigationRail>(
          find.byType(NavigationRail),
        );
        expect(navRail.extended, isTrue);

        expect(find.text('Layout: LARGE (4 columns)'), findsOneWidget);
        final gridView = tester.widget<GridView>(find.byType(GridView));
        final delegate =
            gridView.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
        expect(delegate.crossAxisCount, 4);
      },
    );

    testWidgets('Tabs switch and preserve state between Home and Profile', (
      tester,
    ) async {
      await pumpAuthenticatedApp(tester, 400);

      // Verify initially on Home
      expect(find.text('Home Dashboard'), findsOneWidget);

      // Switch to Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();

      // Verify Profile page
      expect(find.text('Test Staff'), findsOneWidget);
      expect(find.text('staff@vidi-vaxly.local'), findsOneWidget);
      expect(find.text('STAFF'), findsOneWidget);
      expect(find.text('Puskesmas Test'), findsOneWidget);

      // Switch back to Dashboard tab
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Home Dashboard'), findsOneWidget);
    });
  });
}
