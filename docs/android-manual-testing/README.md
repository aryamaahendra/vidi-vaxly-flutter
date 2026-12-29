# AlDol Android manual test checklist

Start with **A01–A10** on every build. Run B–F for broader coverage, then G with a test administrator. Follow the numbered steps in each case. Button names use the English interface. Each checkbox means the expected result was observed. Record **Fail** or **Blocked** beside unchecked cases with a reason. A missing test fixture counts as blocked.

**Run details** — Build or commit _____ · Device _____ · Android version _____ · Language _____ · Tester/date _____

## Test sections

- [A. Basic end-to-end run](a-end-to-end.md) (A01–A10)
- [B. Account, navigation and Android behavior](b-account-navigation.md) (B01–B09)
- [C. Children, KMS and scanning](c-children-kms-scanning.md) (C01–C16)
- [D. Visit form and record integrity](d-visits.md) (D01–D07)
- [E. Dashboard, outreach and Posyandu schedules](e-dashboard-outreach-schedules.md) (E01–E07)
- [F. Offline field work and synchronization](f-offline-sync.md) (F01–F07)
- [G. Controlled failures and conflicts](g-failures-conflicts.md) (G01–G11)

## Set up

- Use a test server and fictional records only. Use an Android phone for the camera checks. For a local debug build, run `flutter run -d <device-id> --dart-define=API_BASE_URL=<test-server-url>` with the placeholders replaced. Use a URL reachable from Android. The emulator reaches the host at `10.0.2.2`. Leave mock authentication off.
- Use the server origin without an added `/api` suffix. Confirm `GET /api/health` responds from the Android device. Check that the admin dashboard and the app use the same test database.
- Run any section independently using its setup below. Before switching accounts or sections, return online and check **Dashboard → Sync & Conflicts**. Finish pending work first. Never clear app storage, reset, or discard on a device holding real records.

### Manual Testing menu

On a dedicated test server configured using the backend guide `docs/manual-testing.md`, sign in to the web dashboard as the fixed test administrator. Choose Development → Manual Testing. Use the listed staff accounts on Android with credentials supplied privately. Prepare one section at a time after syncing all devices. Refresh the app online after preparation. The run reference supplies fictional inputs, record IDs and expected results. A leaves registration to the tester. C includes two valid QR codes and an unknown code. Use the unused NIKs for registrations and collisions. In F05 create the walk-in on B only after A disconnects.

Runs add records. E replaces generated schedules. Reset removes generated records and their visits, preserving app registrations and accounts. Only reset on disposable installations after all queues are empty. Start with fresh local test storage after a reset.

For G07–G10 refresh Field sessions and identify A by login time. Choose Delay next visit save, Revoke session or Fail next list as instructed. Delays and list errors expire after two minutes or one use. Cancel fault disarms the current fault. Revoked sessions require login.

For G11 add `--dart-define=MANUAL_TESTING=true` to the debug launch command. After closing the disposable app, run `adb shell run-as com.aldol.app touch app_flutter/qa-block-open`. Launch and check retry and cancellation. Run `adb shell run-as com.aldol.app rm app_flutter/qa-block-open` before retrying. This flag affects database opening only in debug builds with an existing database.

### Backend preparation for the test administrator

1. Sign in to the test web dashboard as an active `ADMIN`. In Facilities (`/dashboard/facilities`), verify a Posyandu in village A and a Puskesmas covering a district with villages A and B. Check the full Wilayah path from province to village. Prepare a second Posyandu for E06.
2. In Staff (`/dashboard/staff`), create or reuse active `STAFF` accounts. Open each staff detail page and check its facility assignments against the table. Use distinct sign-ins. The labels below are suggested aliases, not built-in users. Give the tester email and password privately. Keep credentials out of this checklist and screenshots.
3. Verify each required account can sign in on Android and that Profile lists exactly the expected facilities. For A01, leave the fresh installation signed out and verify on another device. If assignments differ, check the staff detail page and sign in again before testing.
4. Verify the required Wilayah, vaccines, dose schedules and reaction types are available on the test server. For each section, record expected values from the backend before running the cases. Use a unique run label in fictional names so repeat runs are easy to distinguish.

| Account alias | Backend assignment | Needed for |
| --- | --- | --- |
| Field | Exactly one Posyandu in village A | Main Android tester in A–G |
| District | Exactly one Puskesmas covering villages A and B | C06 and wider roster checks |
| Unassigned | Active staff with zero facility assignments | B09 |
| Empty | One facility in a separate area with no overdue children in the initial view | E03 |
| Peer | Same Posyandu as Field, separate account | Independent server checks in F and G |
| Other | Separate staff account for the account switch, e.g. Empty | G09 |

**Run notes** — Test environment _____ · Run label _____ · Village A / B _____ · Posyandu _____ · Puskesmas _____ · Account aliases verified _____

## Finish and report

Return online, sync, and confirm **All Synced**. Verify the final child and visit counts independently, sign out, and restore Android font and network settings. Remove test exports from the device.

For each failure record the case ID, build, device, connectivity, exact steps, expected result, actual result and reproducibility. Attach only redacted evidence. Flag wrong-child data, cross-account exposure, lost pending work, duplicate committed doses or editable committed visits immediately. Stop using the affected fixture until the failure is documented.
