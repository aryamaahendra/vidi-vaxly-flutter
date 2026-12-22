## Project

- Flutter (Dart) app, small-medium. Dev **new to Flutter**: keep code simple, readable. Add short comments explaining "why?".
- Targets: **Android first, iOS second**. Linux desktop is used only as a fast local test runner during development.
- Core: login, token storage, REST API.
- Responsive layout (phone, tablet, wide test window), shared logic.
- UI text supports **Bahasa Indonesia (`id`)** and **English (`en`)** via `flutter gen-l10n` (`lib/l10n/`) plus `FLocalizations` delegates for Forui built-in widget labels (`docs/adr/0007-ui-localization-gen-l10n.md`). Never mix languages in UI copy, and never translate clinical or administrative data (names, addresses, Wilayah/Facility/Vaccine/Reaction Type names, notes, IDs). Keep 100% ARB key parity between `app_en.arb` and `app_id.arb`.

## Hard constraints

- **No new packages without asking.** Explain need first. Includes test and mock packages.
- Stack: `forui` (touch theme), `remixicon` (`RemixIcons`), `flutter_riverpod`, `go_router`, `dio`, `flutter_secure_storage`, `google_fonts`, `flutter_svg`, `drift` + `sqlcipher_flutter_libs`, `connectivity_plus`, `flutter_localizations`, `intl`. Material router is used strictly as an invisible platform root shell.
- **No code generation** (`freezed`, `json_serializable`, `riverpod_generator`) — write plain Dart classes with `fromJson` / `toJson`. **Scoped exceptions:** `drift_dev` + `build_runner` is allowed strictly for the Drift local SQLite database layer (`docs/adr/0006-online-first-offline-sync-architecture.md`), and `flutter gen-l10n` is allowed strictly for UI localization (`docs/adr/0007-ui-localization-gen-l10n.md`).
- **No Clean Architecture layers** (no `domain/`, no use cases).
- **Versions:** read `pubspec.yaml`, `pubspec.lock`. Code for those versions, not old memory. Unsure API exists? Check package docs or pub cache source.

## Architecture: feature-first

```
lib/
  app/        # wiring only: app widget, router, theme, adaptive shell
  core/       # app-wide, feature-agnostic: auth session, config, errors, network, storage, utils, base widgets
  features/   # one folder per feature, each with data/ and presentation/
  shared/     # widgets/models used by 2+ features
test/         # mirrors lib/
```

Rules (strict):

1. Flow: **screen -> provider -> repository -> API client**. Screens never touch Dio.
2. Widget or model stays inside feature. Move to `shared/` only when **second** feature needs it.
3. **Features never import other features.** Share via `core/` or `shared/`. Feature A needs data from B? Move provider to `core/` or `shared/`, notify dev.
4. Only `app/` imports `features/`.
5. `core/` = app-agnostic infrastructure. `shared/` = UI or logic reused by features. Domain knowledge goes in `shared/`, not `core/`.
6. Feature structure: `data/` (repositories, models) and `presentation/` (views, widgets, with `presentation/providers/` for state).
7. Delete feature = delete feature folder + route and nav in `app/`.
8. Layout above not complete. Run `ls` check actual files.

## Riverpod

- Wrap app in `ProviderScope` in `main.dart`.
- Use `Notifier` / `AsyncNotifier` with `NotifierProvider` / `AsyncNotifierProvider`. Use `Provider` / `FutureProvider` for simple read values.
- **Do not use** `StateNotifier`, `StateProvider`, `ChangeNotifier`, or `flutter_riverpod/legacy.dart`.
- Riverpod 3 auto-retries failed providers. Our providers must show errors immediately. Disable retry where hiding errors (check `retry` option in installed version docs).
- `ref.watch` in `build()`. `ref.read` in callbacks (clicks). Never `ref.read` in `build()` for display data.
- Use `ref.listen` (not `watch`) for side effects (snackbars, navigation).
- Check `ref.mounted` / `context.mounted` after `await` before using `ref` or `context`.
- Expose repositories via providers (`authRepositoryProvider`, etc.) for test overrides.
- Feature providers go in `presentation/providers/`. App-wide providers go in `core/`.

## Errors and loading

- Repositories catch `DioException`, throw `AppException(message)` with friendly text ("No internet connection", "Wrong email or password", "Something went wrong. Please try again.").
- Flow into `AsyncValue.error`. Screens show `error.message`, give retry option where fit.
- Screens never see `DioException`, status codes, or raw responses.
- Handle **loading, error and empty** states on all request screens. Use `.when(...)` or `switch` on `AsyncValue`. Never leave error case empty.

## Models

- Plain Dart classes, `final` fields, `const` constructor, immutable.
- Add `fromJson` / `toJson` / `copyWith` only when used.

## Networking, auth and session

Details in `docs/agents/networking.md`. **Read before touching `core/network/`, `core/auth/`, `core/storage/`, or router auth redirect.** Summary:

- Main Dio instance in `core/network/api_client.dart`. Token refresh uses **separate plain Dio** without interceptor.
- Store tokens **only** via `TokenStorage` (`flutter_secure_storage`). Never `shared_preferences`. Never log tokens, auth headers, bodies.
- Base URL, endpoints, `useMockAuth` flag live **only** in `core/config/app_config.dart`. No hardcoded URLs elsewhere.
- If `useMockAuth` true, repository provider returns mock. Keep real API code intact.
- Desktop and web secure storage is **development only**. Never consider secure there.

## Router (go_router)

- Create `GoRouter` **once** inside provider. Never rebuild in `build`.
- Redirects follow session state. Unauthenticated -> `/login`. Authenticated users leave `/login`. Session `unknown` -> show splash, not `/login`.
- Use `context.go` for top-level nav (replaces stack). Use `context.push` for detail pages with back button.

## Responsive UI

- Layout depends on **width only**. No `Platform.isX` or `kIsWeb` for layout.
- Breakpoints (Material 3 window size classes) defined **only** in `core/utils/breakpoints.dart`: compact < 600, medium 600-839, expanded 840-1199, large 1200-1599, extra large 1600+.
- App-wide layout (shell, navigation type): use `MediaQuery.sizeOf(context).width` with `breakpoints.dart`. Never `MediaQuery.of(context).size`.
- Inside page or card: use `LayoutBuilder` / `ResponsiveBuilder` constraints.
- Nav: 2-state Forui navigation — compact (< 600) = `FBottomNavigationBar`, medium and wider (>= 600) = `FSidebar`. Define destinations in a single shared list.
- `ResponsiveBuilder` and `ContentConstraint` are custom widgets in `shared/widgets/`, not packages. Wrap forms/content in `ContentConstraint`.
- Rearrange same widgets per screen size. Do not clone whole pages.
- **Design compact first**, then expand.

## UI and Flutter gotchas

Look and feel (tokens, color meaning, typography roles, components): `docs/agents/ui-design.md`. **Read before creating or restyling any screen or shared widget.**

- Use Forui theme values (`context.theme` / `FTheme.of(context)`, `context.theme.colors`, `context.theme.typography`) and `ClinicalStatusColors` / `AppVisualTokens` extensions. Always use Forui's touch theme variant (`touch: true`). No hardcoded colors or font sizes, and no Material UI widgets inside screens or shared components.
- Use Remix icons from `RemixIcons` (`remixicon`).
- No fixed width/height breaking small screens. No fixed-height text boxes (allow big system fonts). Use `Expanded`, `Flexible`, `Wrap`, constraints.
- Pages must scroll (`ListView` / `SingleChildScrollView`) avoiding RenderFlex overflow. Respect `SafeArea` and keyboard insets.
- Tap targets min 48x48 on compact.
- Keep `build()` small. Extract widgets as **classes**, not helper methods.
- Dispose `TextEditingController`, `FocusNode`, `ScrollController` in `dispose()`.
- **Use current APIs, avoid deprecated:**

  | Old | Use instead |
  |---|---|
  | `color.withOpacity(x)` | `color.withValues(alpha: x)` |
  | `WillPopScope` | `PopScope` |
  | `textScaleFactor` | `textScaler` |
  | `MediaQuery.of(context).size` | `MediaQuery.sizeOf(context)` |

## Code style

- Style rules in `analysis_options.yaml` (`flutter_lints`, `avoid_print`, `prefer_const_constructors`, `use_build_context_synchronously`). Never ignore lint without comment reason.
- Files `snake_case.dart`, one main class per file matching name. Prefer separate files with clean imports over `part` / `part of`.
- Clear names over comments. Comment anything beginner finds hard.
- No `print`. `debugPrint` only for temp debugging, delete after.

### File size & splitting

- Keep production files under **~350 lines**; split proactively when a file passes ~400 lines or mixes multiple responsibilities.
- **Screens & forms (`views/`):** Keep screens focused on layout, controller lifecycle, and submission wiring. Extract sections, cards, dialogs, and empty/error states into dedicated widget classes in `presentation/widgets/`.
- **Shared vs. feature widgets:** Keep extracted widgets inside their feature; move to `shared/widgets/` once a second feature needs them.
- **Providers (`providers/`):** One domain/concern per file; give complex `Notifier` controllers (>150 lines) their own file.
- **Repositories (`repositories/`):** Keep real Dio repositories and `Mock*Repository` classes in separate files (`mocks/mock_<name>_repository.dart`).
- **Tests (`test/`):** Split test files by screen or behavior group when they pass ~500 lines; share fakes/fixtures in `test/helpers/`.

## Android notes

- Emulator accesses host via `http://10.0.2.2:<port>`, not `localhost`. Real phone needs PC LAN IP.
- Production needs HTTPS. Ask before setting cleartext-traffic.
- Android edits restricted to: permissions, application id/namespace, app label, allowBackup, debug cleartext, and key.properties signing in `android/app/build.gradle.kts`. Full guide: `docs/agents/android.md`.

## Commands

```
flutter pub get          # install dependencies
flutter devices          # list targets
flutter run -d <device>  # run
dart format .            # format
flutter analyze          # must report no issues
flutter test             # run tests
```

- Current targets: Android emulator/device (primary) and iOS (secondary); Linux desktop is used only as a fast local test runner. Launch emulator via `flutter emulators --launch <id>` before running Android.
- Add platforms later: `flutter create --platforms=<name> .` (keeps code safe).

## Testing

- Add/update tests for new logic, screens. Mirror `lib/` paths in tests.
- **No mock packages.** Write small fakes (`FakeTokenStorage`, `FakeAuthRepository`) in `test/helpers/`.
- Never use real secure storage or network in tests. Override providers:

  ```dart
  ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
    ],
    child: const App(),
  )
  ```
- Interceptor test cases listed in `docs/agents/networking.md`.
- Test responsive widgets at 400, 700, 1000, 1400 logical px wide; verify navigation changes.

## Definition of done

Before done, pass `dart format .`, `flutter analyze`, and `flutter test`.

## Git

- Small Conventional Commits: `<type>(<scope>): <imperative summary>` (e.g. `feat(profile): add profile page`, `fix(network): stop token refresh loop`). Terse text. Use `caveman-commit` skill if present.
- Never commit secrets, tokens, API keys, or real `.env` values.

## Working agreements

- Make minimal changes for task. No touching unrelated code.
- Rule conflicts? Inform before work.
- Unclear requirement + hard undo? Ask **one** short question. Else pick simplest path, state assumption.
- Failure happens: state cause plain, fix, move forward.
- Done? Summarize changes, how to run/test, manual steps needed.

## More docs

- Networking, auth refresh, session: `docs/agents/networking.md`
- Issue tracker (markdown in `.scratch/`): `docs/agents/issue-tracker.md`
- Domain docs (`GLOSSARY.md` + `docs/adr/`): `docs/agents/domain.md`
- Flutter & Dart skills guide: `docs/agents/skills-hub.md`
- UI design system: `docs/agents/ui-design.md`
- Android setup and signing: `docs/agents/android.md`