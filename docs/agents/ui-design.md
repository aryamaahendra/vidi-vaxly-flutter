# UI design: Classic + Plush

Read this before creating or restyling any screen or shared widget. Layout, breakpoints, and the Forui/Material rules stay in `AGENTS.md`; this file owns the look.

**Classic + Plush**: flat, high-contrast surfaces with crisp `1.5px` borders and cushioned corners. Depth comes from borders and tint, never from drop shadows.

The numbers (hex, radii, border width) live in `lib/core/theme/app_visual_tokens.dart` and `lib/app/theme.dart`. Read them there; this file holds the rules the code cannot say.

## Principles

- **Clinical clarity**: legible type, tabular numerals for record data, unambiguous status colors.
- **Maximum workspace**: no top app bar on any screen. Navigation is the bottom bar (compact) or sidebar (medium and wider).
- **Dual-theme parity**: every surface, border, badge, and state is checked in both themes, **Sage Botanical** (light) and **Obsidian Violet** (dark). A screen done in one theme is not done.

## Tokens

Reach every color and radius through the theme, never a literal:

| Need | Source |
|---|---|
| Surface, ink, border, accent, warn/danger/info colors, radii | `context.visualTokens` (`AppVisualTokens`) |
| Status meaning (up to date, overdue, due soon, draft, committed) | `ClinicalStatusColors` from `FThemeData` extensions |
| Forui widget colors and text | `context.theme.colors`, `context.theme.typography` |
| Initials avatar tints | `tokens.avatarTones` |

Only `kColorThemes` swatches in `core/theme/app_appearance.dart` hold literal colors (theme-picker previews).

### Pairing

A fill always travels with its foreground token, so contrast holds in both themes:

| Fill | Foreground |
|---|---|
| `primary` | `onPrimary` |
| `ochre` | `onOchre` |
| `coral` | `onCoral` |
| `ink` | `onInk` |
| `coralSoft` | `crimson` |
| `ochreSoft` | `warnText` |
| `skySoft` | `skyText` |

### Meaning of color

- `primary`: main call to action, primary button fill.
- `tealDeep`: active nav destination, "up to date" status, input focus ring.
- `ochre*` / `warn*`: pending, due soon, 0-facility guard banners.
- `coral*` / `crimson`: overdue, AEFI, errors, destructive actions.
- `sky*`: neutral information.

Prefer `ClinicalStatusColors` over raw tokens when the color encodes a vaccination status, so one status looks the same on every screen.

### Radius

Take the radius from the token that names the role:

| Role | Token |
|---|---|
| Cards, alert banners, snackbars | `cardRadius` |
| Buttons | `buttonRadius` |
| Inputs, selects, inner tiles | `inputRadius` |
| Nested containers | `innerRadius` |
| Chips and badges | `badgeRadius` |
| Modals and sheets | `modalRadius` |

## Typography

Fonts load through `google_fonts` in `app/theme.dart`. Pick by role:

- **Display** (Bricolage Grotesque, via `AppTheme.displayTextStyle`): headings, child and clinician names, modal titles. Bold. Card/section titles at body-large size, alert titles one step smaller.
- **Body** (Plus Jakarta Sans, the Forui default): copy, labels, buttons, nav labels.
- **Mono** (IBM Plex Mono, via `AppTheme.monoTextStyle`): medical record IDs, emails, dates, weights, dose counts, KPI numbers. It already enables tabular figures, which keeps columns of numbers aligned.

Size comes from `context.theme.typography`. Micro labels (nav labels, metadata rows) take the smallest typography steps.

## Surfaces and components

Build on the shared widgets in `shared/widgets/` before writing a new one:

| Need | Widget |
|---|---|
| Card (static or tappable) | `AppSurfaceCard` |
| Alert / warning / error banner | `AppAlertBanner` |
| Status label | `StatusBadge` |
| Chips and filters | `AppPillChip`, `AppChoiceChip`, `AppFilterChip` |
| Segmented choice | `AppSegmentedControl` |
| Avatar | `InitialsAvatar` |
| Hero summary block | `AppHeroCard` |
| Brand logo | `BrandMark` |

Conventions the code does not enforce:

- **Child list card** ("dossier"): MRN in mono plus status label on top, child name in display type with a chevron, a three-column metric strip (age and sex, doses, weight) between hairline dividers, then a metadata row (wilayah, guardian, last visit).
- **Home user row** ("hairline"): unboxed, avatar, clinician name over mono email, hairline divider below.
- **Pagination** ("minimal"): hairline above, per-page select, compact page jump.
- **Hairline** = `FDivider` with `color: tokens.divider` and `width: 1` (`padding: EdgeInsets.zero`). Do not draw dividers with raw `Container`s; use `tokens.borderWidth` (`1.5px`) on card, button, badge, alert, and bordered icon-box edges.
- **Border width**: never hardcode `1.0` or `1.25` for component borders — always use `tokens.borderWidth` (or `1` strictly on `FDivider` hairlines).
- **Forui first**: always use Forui primitives instead of hand-rolling `Container` / `FTappable` equivalents:
  - Buttons: `FButton` / `FButton.icon` (use `prefix` / `suffix` slots and `size: .lg` for 48px touch targets; avoid `FButton.raw` with `.all(...)` decoration overrides that strip pressed/hover/disabled states).
  - **Primary buttons**: every primary CTA (e.g. `Sinkronkan Sekarang`, `Pindai Kartu KMS`, `Catat Kunjungan`) must use `FButton(variant: .primary, size: .lg)` directly with `18px` icons and **no** per-screen fill, border, radius, or font-size overrides. `AppTheme.buildForui` (`buttonStyles`) owns the Classic + Plush geometry globally: `colors.primary` / `colors.primaryForeground`, `tokens.borderWidth` (`1.5px`) border using `colors.border`, `tokens.buttonRadius` corner radius (shared with `.outline`/`.secondary`/`.destructive`/`.ghost`), and `48px` min height (`.lg`). Never fake a primary button with `variant: .outline` + a tinted `primarySoft` background.
  - Badges & counts: `FBadge` or `StatusBadge` (with `tokens.badgeRadius` and `tokens.borderWidth`).
  - Dividers: `FDivider` (horizontal or vertical).
  - Alerts & banners: `FAlert` or `AppAlertBanner`.
  - Cards & empty states: `FCard` or `AppSurfaceCard` (avoid redundant inner `ClipRRect` when `clipBehavior: Clip.antiAlias` is set).
  - Progress bars: `FDeterminateProgress` directly (no extra `ClipRRect` pill wrapper).
  - Action buttons inside cards: `FButton` with `tokens.buttonRadius`, not `tokens.inputRadius`.
- **Scan** is the primary action. A raised center scan button in the bottom bar is the target design; keep the destination list in `app_shell.dart` the single source for nav.
- **Floating action**: right-aligned, clear of the bottom bar. Snackbars float above the bottom bar, with `cardRadius` and the border.
- **Scrolling content** uses the standard page padding: 16 horizontal (via `ContentConstraint`), 16 top, 32 bottom (or `context.floatingDockBottomPadding`), and 20 between sections. Card padding defaults to 16 (`14` for compact alert/status cards, `20` for centered error cards).

## Accessibility

- **Touch targets** are 48x48 or larger.
- **Icon-only buttons** carry a semantic label (`Semantics` or tooltip); decorative icons are excluded from semantics.
- **Alerts** announce as live regions; snackbars announce politely.
- **Focus**: keyboard focus shows a visible ring (`tokens.ringColor` or the Forui default).
- **Reduced motion**: when `MediaQuery.disableAnimationsOf(context)` is true, skip hover/press transitions.
- **Icons**: `RemixIcons` only, 16 to 22 px, consistent line/fill weight per state (use `_fill` for active navigation items, `_line` otherwise).

## Done when

- Every color, border width, and radius in the diff comes from a token, with its pairing intact.
- Buttons, badges, dividers, alerts, cards, and progress bars use Forui primitives (or shared wrappers) with no hand-rolled `Container` / `FTappable` replacements.
- Primary CTAs use plain `FButton(variant: .primary, size: .lg)` with `18px` icons and no per-screen fill/border/radius/typography overrides.
- Page padding and section gaps follow the 16 top / 20 between sections standard.
- The screen was viewed in both themes.
- Record data (IDs, dates, weights, doses) is mono.
