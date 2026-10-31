## Project overview

- Flutter app (Dart), small to medium size, built by a developer who is **new to Flutter**. Keep code simple and readable, and add short comments where a beginner would be confused.
- **Primary target: Android.** iOS may come later. Desktop (or Chrome) is used for development while the Android SDK is not installed.
- Core features: login, token storage, and consuming a REST API.
- Layout must be **responsive** (phone, tablet, desktop) while the logic stays shared.
- UI text may be hardcoded in English for now. Do not add localization packages (`intl`, `flutter_localizations`) without asking.

## Tech stack

|Need|Package|
|---|---|
|UI|Material 3 (built in)|
|State management|`flutter_riverpod`|
|Navigation|`go_router`|
|HTTP|`dio`|
|Token storage|`flutter_secure_storage`|
|Fonts|`google_fonts`|
|SVG icons|`flutter_svg`|

- **Do not add new packages** without asking. Explain why one is needed first. This includes testing and mocking packages (no `mockito` / `mocktail`).
- No code generation (`freezed`, `json_serializable`, `build_runner`, `riverpod_generator`) for now. Write plain Dart classes with `fromJson` / `toJson`.
- No Clean Architecture layers (no `domain/` or use-case folders).

### Versions

- Read `pubspec.yaml` and `pubspec.lock` for the real versions. Write code for **those** versions, not for older APIs you remember.
- Developer: fill in the table below so agents do not guess. Update it when you upgrade.

|Item|Version|
|---|---|
|Flutter / Dart SDK|Flutter 3.47.9 / Dart 3.13.7 (SDK `^3.13.7`)|
|`flutter_riverpod`|3.4.3 (use the Riverpod 2+ `Notifier` API)|
|`go_router`|18.1.2|
|`dio`|5.11.1|

## Architecture: feature-first

```
lib/
  main.dart                       # runApp(ProviderScope(child: App()))
  app/
    app.dart                      # MaterialApp.router, theme
    router.dart                   # go_router config + auth redirect
    theme.dart                    # Material 3 ThemeData, text theme
    shell/app_shell.dart          # adaptive navigation (bottom bar / rail)
  core/
    auth/session_provider.dart    # app-wide login state (see "Session state")
    config/app_config.dart        # base URL, endpoints, useMockAuth flag
    errors/app_exception.dart     # the ONE exception type shown to users
    network/api_client.dart       # the ONE main Dio instance (+ refresh Dio)
    network/auth_interceptor.dart
    storage/token_storage.dart    # wraps flutter_secure_storage
    utils/breakpoints.dart        # the ONLY place for breakpoint numbers
    widgets/
      content_constraint.dart     # max-width wrapper (custom widget, not a package)
      responsive_builder.dart     # width-based builder (custom widget, not a package)
  features/
    auth/
      data/                       # repository, models
      presentation/               # pages, widgets, providers
    home/
    profile/
  shared/
    widgets/                      # feature-level widgets used by 2+ features
test/                             # mirrors lib/ (see "Testing")
```

### Layer rules (strict)

1. **Screens never call Dio directly.** Flow is: screen -> provider -> repository -> API client.
2. A widget or model stays inside its feature. Move it to `shared/` only when a **second** feature needs it.
3. Features must not import from other features at all. Share through `shared/` or `core/`. Example: login state lives in `core/auth/`, so `profile` and `router.dart` can read it without importing `features/auth`.
4. `app/` (router, shell, theme) is the only place allowed to import from `features/`, because it wires features together.
5. Start each new feature with just `data/` and `presentation/`. Add folders only when one gets crowded.
6. New feature = new folder under `features/`. Deleting a feature should mean deleting its folder (plus its route and nav entry in `app/`).

## State management (Riverpod)

- Wrap the app in `ProviderScope` in `main.dart`.
- Use `Notifier` / `AsyncNotifier` with `NotifierProvider` / `AsyncNotifierProvider`. For simple read-only values use `Provider` or `FutureProvider`.
- **Do not use** `StateNotifier`, `StateNotifierProvider`, `ChangeNotifier`, or `StateProvider`.
- Expose loading / error / data with `AsyncValue`. In widgets, handle all three with `.when(...)` (or a `switch` on the value). Never leave the error case empty.
- In `build()` use `ref.watch`. In callbacks (button taps) use `ref.read`. Never call `ref.read` inside `build()` to get data you display.
- Repositories are exposed through providers (for example `authRepositoryProvider`) so tests can override them.
- Keep providers close to their feature (`presentation/providers/`), except app-wide ones in `core/`.

## Error handling

- Repositories catch `DioException` and throw `AppException(message)` with a short, user-friendly message (for example "No internet connection", "Wrong email or password", "Something went wrong. Please try again.").
- Providers let that exception flow into `AsyncValue.error`. Screens show `error.message` and offer a retry where it makes sense.
- Screens never see `DioException`, status codes, or raw response bodies.
- Every request-driven screen shows a loading state, an error state, and an empty state (when a list can be empty).

## Models

- Plain Dart classes with `final` fields and a `const` constructor. Treat them as immutable.
- Provide `fromJson` and `toJson` only when the model actually needs them.
- Add `copyWith` only when something actually uses it.

## Networking and auth

- One main Dio instance, created in `core/network/api_client.dart`, with timeouts and `AuthInterceptor` attached.
- `AuthInterceptor` adds `Authorization: Bearer <access_token>`.
- **Refresh flow (strict):**
  - On a 401, try the refresh endpoint **once**, retry the original request, and if refresh fails clear tokens and log the user out.
  - The refresh call must use a **separate plain Dio instance** (no `AuthInterceptor`), created in `api_client.dart`. Otherwise a 401 on refresh triggers the interceptor again.
  - Never try to refresh when the failing request is the login or refresh endpoint itself.
  - Mark a retried request (for example `options.extra['retried'] = true`) and never retry it twice.
  - If several requests get a 401 at the same time, they must **share one in-flight refresh** (keep a single `Future` and have the others await it). Do not start several refresh calls.
  - On logout caused by a failed refresh, update the session provider so the router redirects to `/login`.
- Tokens are stored **only** with `flutter_secure_storage` (via `TokenStorage`). Never use `shared_preferences` for tokens. Never log tokens.
- Logging: if `LogInterceptor` is used, never log headers (especially `Authorization`) or request/response bodies of auth endpoints, and disable it in release builds. Remove temporary logging when done.
- `flutter_secure_storage` is not truly secure on Chrome/web and needs extra setup on some desktop platforms. Treat web/desktop storage as **development only**. Do not claim it is secure there.
- Base URL, endpoints and the `useMockAuth` flag live **only** in `core/config/app_config.dart`. No hardcoded URLs elsewhere.
- When `useMockAuth` is true, the repository provider returns a mock-data repository so the app runs without a backend. Real API code must remain intact and be used when the flag is false.

### Session state

- `core/auth/session_provider.dart` holds the login status: `unknown` (still reading the stored token at startup), `authenticated`, or `unauthenticated`.
- The auth repository/notifier and `AuthInterceptor` update it on login and logout. The router and other features only read it.
- While the status is `unknown`, the router shows a simple splash/loading screen. It must not flash `/login` first.

### Router

- Unauthenticated users go to `/login`. Authenticated users are sent away from `/login`.
- The router must refresh when session state changes (for example with `refreshListenable` fed by the session provider).
- Do not create a new `GoRouter` on every rebuild. Create it once (in a provider) and let it listen to the session.

### Android notes

- The emulator reaches a local server at `http://10.0.2.2:<port>`, not `localhost`. A physical phone needs the computer's LAN IP.
- Use HTTPS in production. Android blocks plain `http` by default, so ask before adding any cleartext-traffic setting.
- The `INTERNET` permission must be in the **main** `AndroidManifest.xml` (not only debug/profile).

## Responsive UI rules

- Decide layout by **width only**. Do not use `Platform.isX` or `kIsWeb` to choose a layout.
- Breakpoints (Material 3 window size classes), defined only in `core/utils/breakpoints.dart`:
  - compact: under 600
  - medium: 600 to 839
  - expanded: 840 to 1199
  - large: 1200 to 1599
  - extra large: 1600 and up
- **Which width to read:**
  - For app-wide layout (the shell and navigation type), use the window width: `MediaQuery.sizeOf(context).width`, mapped through `breakpoints.dart`.
  - Inside a page or a card, where the available space can differ from the window (for example next to a navigation rail), use `LayoutBuilder` / `ResponsiveBuilder` and its constraints.
  - Do not scatter raw `MediaQuery` calls through widgets. Always use `MediaQuery.sizeOf(context)`, never `MediaQuery.of(context).size`.
- `ResponsiveBuilder` and `ContentConstraint` are **our own small widgets** in `core/widgets/`. They are not packages. Do not add a package for them.
- Navigation: compact = bottom `NavigationBar`, medium = `NavigationRail`, expanded and up = extended `NavigationRail`. Destinations are defined in one list.
- Wrap form and content pages in `ContentConstraint` so they do not stretch on wide screens.
- Rearrange the same small widgets per size. Do not duplicate whole pages per size.
- **Mobile layout is the priority.** Design compact first, then widen.

## UI best practices

- Use theme values (`Theme.of(context)`, `ColorScheme`, `TextTheme`). No hardcoded colors or font sizes in widgets.
- Never hardcode widths or heights that break on small screens. Use `Expanded`, `Flexible`, `Wrap` and constraints.
- Scrollable pages must scroll (`ListView` / `SingleChildScrollView`) to avoid RenderFlex overflow. Respect `SafeArea` and keyboard insets.
- Text must survive larger system font sizes: no fixed-height text containers.
- Tap targets at least 48x48 on compact.
- Use `const` constructors wherever possible.
- Keep `build()` methods small. Extract widgets into classes (not helper methods that return widgets).

## Code style

- Files: `snake_case.dart`, one main class per file, file named after the class.
- Classes: `PascalCase`. Variables and functions: `camelCase`.
- Follow `analysis_options.yaml`. Do not silence lints without a reason in a comment.
- Prefer clear names over comments, but comment anything a beginner would find confusing.
- Handle errors visibly (see "Error handling"). Show a loading state during requests.
- Do not leave `print` statements. Use `debugPrint` only for temporary debugging, and remove it afterward.

## Commands

```
flutter pub get            # install dependencies
flutter run -d <device>    # run (list devices with: flutter devices)
flutter analyze            # must pass with no issues
dart format .              # format all code
flutter test               # run tests
flutter doctor             # check environment
```

- Current dev target is desktop (or Chrome as fallback). **Do not try to build or run for Android** until the Android SDK or a connected phone is confirmed. Check with `flutter devices` first.
- Do not modify `android/` unless a task explicitly requires it. **One standing exception:** adding the `INTERNET` permission to the main `AndroidManifest.xml`.
- Platforms are added later with `flutter create --platforms=<name> .` (for example `ios`). This does not overwrite existing code.

## Testing

- Add or update tests for new logic and screens.
- Test files mirror `lib/`: `lib/features/auth/data/auth_repository.dart` is tested in `test/features/auth/data/auth_repository_test.dart`.
- **No mocking packages.** Write small hand-made fakes, for example `FakeTokenStorage` (keeps tokens in memory) and `FakeAuthRepository`. Put shared fakes in `test/helpers/`.
- Never use the real `flutter_secure_storage` or real network calls in tests. Override providers instead:
  ```dart
  ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
      tokenStorageProvider.overrideWithValue(FakeTokenStorage()),
    ],
    child: const App(),
  )
  ```
- Test the interceptor's key cases: a 401 triggers one refresh, concurrent 401s share one refresh, a failed refresh logs the user out, and a refresh 401 does not loop.
- Widget tests for responsive behavior pump the app at 400, 700, 1000 and 1400 logical pixel widths and assert the right navigation appears.
- Before finishing any task, run `dart format .`, `flutter analyze` and `flutter test`. All must pass.

## Git

- Small, focused commits using Conventional Commits format. Use the commit skill (`caveman-commit`) if available to generate the message, or follow the structure `<type>(<scope>): <imperative summary>` (for example `docs(agents): add AGENTS.md coding guidelines`, `feat(profile): add profile page`, `fix(network): fix token refresh loop`). Keep messages compact and terse.
- Never commit secrets, API keys, tokens or `.env` files with real values.
- Keep Flutter's default `.gitignore`.

## Working agreements for agents

- Make the smallest change that solves the task. Do not refactor unrelated code.
- Follow the architecture and layer rules above. If a task conflicts with them, say so before proceeding.
- If something fails, explain the cause in plain words, fix it, and continue.
- When finished, summarize: what changed, how to run or test it, and anything the developer must do manually.
- If a requirement is unclear, ask one short question rather than guessing on something that is hard to undo.

## Agent skills

### Issue tracker

Local markdown files in `.scratch/`. See `docs/agents/issue-tracker.md`.

### Domain docs

Single-context repository (`GLOSSARY.md` + `docs/adr/`). See `docs/agents/domain.md`.
