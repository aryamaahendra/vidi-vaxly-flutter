# Dart & Flutter Skills Hub

Quick-reference directory for installed Dart and Flutter agent skills, organized by category, trigger condition ("When to use"), and repo-specific considerations.

---

## Flutter Skills (Core)

| Skill | Description | When to use / Trigger | Repo Rules & Notes |
|---|---|---|---|
| [`flutter-fix-layout-issues`](../../.agents/skills/flutter-fix-layout-issues/SKILL.md) | Diagnoses and resolves layout and rendering bugs. | Working with `RenderFlex overflowed`, `Vertical viewport was given unbounded height`, or unbounded constraint errors. | Follow `AGENTS.md`: check `SafeArea`, keyboard insets, and use `Expanded`/`Flexible`/`Wrap`. |
| [`flutter-build-responsive-layout`](../../.agents/skills/flutter-build-responsive-layout/SKILL.md) | Builds responsive UI adapting across screen sizes. | Implementing responsive pages, handling multi-form-factor displays (mobile, tablet, desktop). | **Strict rule**: Use breakpoints from `core/utils/breakpoints.dart` and custom `ResponsiveBuilder`/`ContentConstraint`. Mobile-first. |
| [`flutter-implement-json-serialization`](../../.agents/skills/flutter-implement-json-serialization/SKILL.md) | Maps JSON to plain Dart model classes. | Parsing API JSON responses and serializing request payloads. | **Strict rule**: Plain Dart classes with `const` constructors and manual `fromJson`/`toJson`. No code generation (`freezed`, `build_runner`). |
| [`flutter-add-widget-test`](../../.agents/skills/flutter-add-widget-test/SKILL.md) | Implements component-level widget tests via `WidgetTester`. | Testing widget rendering, user interaction (taps, inputs, scrolls), and UI state changes. | **Strict rule**: No mocking packages (`mockito`/`mocktail`). Use hand-made fakes and override providers in `ProviderScope`. |
| [`flutter-setup-declarative-routing`](../../.agents/skills/flutter-setup-declarative-routing/SKILL.md) | Configures URL-based declarative navigation. | Setting up or updating navigation paths, route guards, deep linking, and browser history. | In this app: `go_router` is configured in `app/router.dart` and listens to `core/auth/session_provider.dart`. |

---

## Dart Skills (Core)

| Skill | Description | When to use / Trigger | Repo Rules & Notes |
|---|---|---|---|
| [`dart-fix-runtime-errors`](../../.agents/skills/dart-fix-runtime-errors/SKILL.md) | Investigates stack traces, locates broken lines, and applies fixes. | Working with unhandled runtime exceptions, crashes, or broken assertions. | Always verify resolution via runtime smoke test and `flutter test`. |
| [`dart-run-static-analysis`](../../.agents/skills/dart-run-static-analysis/SKILL.md) | Executes analyzer checks and applies automated lint fixes. | Running code quality checks before commits or fixing analyzer warnings/errors. | Use `flutter analyze` and `dart format .`. Do not silence lints without justification. |
| [`dart-add-unit-test`](../../.agents/skills/dart-add-unit-test/SKILL.md) | Writes unit tests for functions, classes, and repositories using `package:test`. | Adding unit tests for new logic, models, or repositories, and reproducing bugs test-first. | Keep tests isolated; put shared fakes in `test/helpers/`. |
| [`dart-use-pattern-matching`](../../.agents/skills/dart-use-pattern-matching/SKILL.md) | Applies Dart 3 pattern matching, switch expressions, and destructuring. | Refactoring complex `if-else` chains, handling algebraic types, or parsing polymorphic JSON/state. | Idiomatic Dart 3; preferred for `AsyncValue` handling and state switching. |
| [`dart-resolve-package-conflicts`](../../.agents/skills/dart-resolve-package-conflicts/SKILL.md) | Resolves dependency version mismatch issues during package resolution. | `flutter pub get` fails due to version incompatibilities or conflicting constraints. | Do not add new dependencies without user permission. |

---

## Optional Skills

| Skill | Category | Description | When to use / Trigger |
|---|---|---|---|
| [`dart-write-documentation`](../../.agents/skills/dart-write-documentation/SKILL.md) | Dart | Formats Dart doc comments (`///`) following Effective Dart guidelines. | Documenting public APIs, classes, methods, or complex logic for beginner readability. |
| [`flutter-add-widget-preview`](../../.agents/skills/flutter-add-widget-preview/SKILL.md) | Flutter | Sets up interactive widget previews. | Creating new UI components or screens needing rapid visual validation on desktop/Chrome. |
| [`flutter-add-integration-test`](../../.agents/skills/flutter-add-integration-test/SKILL.md) | Flutter | Implements automated end-to-end flows with `package:integration_test`. | Automating full user workflows, journeys, or regression-testing key end-to-end flows. |
| [`dart-collect-coverage`](../../.agents/skills/dart-collect-coverage/SKILL.md) | Dart | Collects test coverage data and generates LCOV reports. | Auditing test suite coverage or identifying untested code paths. |
