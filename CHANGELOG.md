# Changelog

## 1.0.0 (build 1) — 2026-12-30

### Breaking Changes

- AlDol installs separately from Vidi-Vaxly on Android (`com.aldol.app`). Sync pending edits in Vidi-Vaxly before switching. AlDol cannot import the old encrypted database or its queue.

### Features

- Sign in, view assigned facilities and switch between English and Indonesian or light and dark themes on phones and tablets.
- Review dashboard totals, follow up on overdue doses and browse the Posyandu calendar, eligible children and vaccine preparation lists.
- Search, register and update children and guardians. Scan a code or enter a medical record ID to review triage details.
- View growth charts, contraindications, dose schedules and visit history. Display KMS cards with QR codes and barcodes or export them as PNG files.
- Record measurements, recommended doses and KIPI reports. Save, edit and commit visits.
- Work offline with encrypted local records. Review queued changes, sync on reconnect or manually, and resolve conflicts.

### Fixes

- Preserve queued edits through reauthentication and retries. Warn when a visit submission times out and its outcome is uncertain.
- Keep birth and visit dates consistent across time zones.

### Migrations

- AlDol database upgrades from schema 1 to 2 add missing indexes for children, visits and the sync queue while retaining records and pending edits.

### Backend compatibility

- Use an HTTPS backend supporting Better Auth, the mobile v1 clinical and Posyandu APIs, and `/api/v1/sync/pull` and `/api/v1/sync/push`. Set `API_BASE_URL` at build time.
