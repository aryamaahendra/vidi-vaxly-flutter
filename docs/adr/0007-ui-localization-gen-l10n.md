# UI Localization via Flutter gen-l10n (Bahasa Indonesia & English)

Field Posyandu and Puskesmas staff need the application UI in both Bahasa Indonesia (`id`) and English (`en`), with strict separation between translated UI chrome and untranslated clinical/administrative data, and zero mixed-language strings in any screen or error banner.

We adopt Flutter's official `gen-l10n` (`flutter_localizations` + `intl` + ARB files in `lib/l10n/` with `synthetic-package: false` and committed `app_localizations*.dart` outputs) as a second scoped exception to the repository's no-codegen rule, paired with `FLocalizations` for Forui built-in widgets. Plain Dart string classes were considered to avoid code generation, but `gen-l10n` provides standard ICU plurals, parameterized placeholders, `untranslated-messages-file` checks, and seamless integration with `MaterialApp.router` locale resolution.

To guarantee zero mixed-language leaks:
- Every key in `app_en.arb` and `app_id.arb` must have 100% parity (enforced via `untranslated-messages-file` and an automated unit test).
- Clinical and administrative data (Child/Guardian names, addresses, Wilayah names, Facility names, Vaccine names, Reaction Types, free-text notes, Medical Record IDs, lot numbers) are never translated, while coded enum labels, form validators, sync conflict explanations, and date/age/duration formatting are localized.
- Client-side errors and backend `ApiV1Error` codes (`AppErrorCode` / `rawCode`) are mapped to localized ARB messages in the UI layer rather than rendering raw backend `error.message` text, and official Indonesian proper nouns/acronyms (`Posyandu`, `Puskesmas`, `NIK`, `KIPI`, `KMS`) are retained in both locales alongside the active language's surrounding nouns.
