# AlDol Android manual test checklist

Start with **A01–A10** on every build. Run B–F for broader coverage, then G with a test administrator. Each checkbox means the expected result was observed. Record **Fail** or **Blocked** beside unchecked cases with a reason. A missing test fixture counts as blocked.

**Run details** — Build or commit _____ · Device _____ · Android version _____ · Language _____ · Tester/date _____

## Set up

- Use a test server and fictional records only. Use an Android phone for the camera checks. For a local debug build, run `flutter run -d <device-id> --dart-define=API_BASE_URL=<test-server-url>` with the placeholders replaced. Use a URL reachable from Android. The emulator reaches the host at `10.0.2.2`. Leave mock authentication off.
- Start with a fresh test installation and an assigned staff account. Have a test guardian name, unused 16-digit guardian NIK, phone, and valid village ready. Use a unique child name such as `QA Dolo 042`. Record the generated medical record ID (MRID) _____.
- For later sections, prepare a second child with a prior dose, growth history and an overdue dose, a schedule with known attendance, and a second account with no facilities. Use a second signed-in device to verify server changes when possible.
- Before a new section, return online and check **Dashboard → Sync & Conflicts**. Finish pending work first. Never clear app storage, reset, or discard on a device holding real records.

## A. Basic end-to-end run

Run in order. Use the same child through A10.

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] A01 | Launch the fresh app online. | Startup finishes at Sign In. No child or previous account details appear. |
| [ ] A02 | Sign in as assigned staff. Open Profile, then Dashboard. | The name, role and assigned facilities match the account. Dashboard finishes loading and shows counts or explicit empty states. |
| [ ] A03 | Tap Register Child. Enter the unique name, birth date and sex. Complete the region through village. Leave child NIK blank. Enter guardian name, NIK and phone, keep the same region and submit once. | Registration succeeds. One child appears in Children. The child has an MRID and the correct guardian. |
| [ ] A04 | Search Children by the MRID. Open the result and compare demographics, region and guardian. Copy the MRID from the KMS card. | All details match A03. The copied ID matches the displayed ID exactly. |
| [ ] A05 | Open Scanner, paste the ID and submit with the keyboard. Tap Open Full Record. | Triage and the full record show the same child and MRID. |
| [ ] A06 | Tap Record Visit. Check the facility and date. Enable growth measurement, enter 8.2 kg and 70 cm, then Save as Draft. | One editable draft appears in the visit timeline. It has no committed status. |
| [ ] A07 | Open Edit Draft. Check the saved values, change weight to 8.4 kg and save. Reopen it. | The same draft shows 8.4 kg and 70 cm. There is no second visit. |
| [ ] A08 | Select Commit Visit from the timeline. Cancel once, then repeat and confirm. Refresh the record. | Cancel leaves the draft editable. Confirmation produces one locked, committed visit. Growth history shows the final measurement on the visit date. |
| [ ] A09 | With the queue empty, force-stop AlDol from Android Settings and reopen online. Search by MRID. | A valid session returns to Dashboard. The child and single committed visit persist. |
| [ ] A10 | Sign out from Profile. Press Android Back, then relaunch. | Sign In remains required. Back and relaunch cannot reveal the previous clinical screens. |

## B. Account, navigation and Android behavior

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] B01 | Submit empty credentials, then an invalid email and a five-character password. Toggle password visibility twice. | Required and format errors appear. Passwords under six characters are rejected. The toggle preserves the text and hides it again. |
| [ ] B02 | Enter a valid email with a wrong password of at least six characters. Correct it and tap Sign In twice quickly. | The first attempt shows a readable error and allows correction. The second opens one Dashboard without stacked screens. |
| [ ] B03 | With no stored session, disable Wi-Fi and mobile data. Try signing in, then reconnect and try again. | Offline sign-in fails clearly and stays on Sign In. Valid credentials work after reconnection. |
| [ ] B04 | Visit Dashboard, Scanner, Children, Overdue and Profile. Open a child from Children and use Android Back. | Each destination displays its own content and selection. Back returns from the child to the roster. |
| [ ] B05 | Change language between English and Bahasa Indonesia. Check a validation message, dates, statuses, a confirmation and Profile. Relaunch. | The selected language persists. UI labels use one language. Names, Wilayah, facilities, vaccines, reaction names, notes and IDs remain unchanged. |
| [ ] B06 | Switch light and dark themes. Inspect forms, errors and status badges, then relaunch. | The chosen theme persists. Text, selected controls and disabled states remain distinguishable. |
| [ ] B07 | Test at about 400, 700, 1000 and 1400 logical px using a phone and resizable emulator. Open lists, forms and dialogs. | Bottom navigation below 600 changes to a sidebar at 600 and above. All five destinations remain accessible. No clipped actions or overflow stripes. |
| [ ] B08 | Set Android font size to largest. In registration, focus the last field, rotate, scroll, dismiss the keyboard and return from Home. | Entered data stays with the correct fields. Labels wrap and the submit button is reachable. No crash or accidental submission. |
| [ ] B09 | Sign in as staff with zero facilities. Check Profile, Dashboard and Record Visit from triage, child detail and Overdue wherever records are visible. | Missing assignment is explained. Visit creation is disabled or blocked at each entry point. No visit is queued. |

## C. Children, KMS and scanning

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] C01 | Search separately by partial name, known NIK and MRID. Try an impossible search, then clear it. | Each known search includes the correct child. No matches gives an empty state. Clearing restores the roster. |
| [ ] C02 | With multiple pages, combine sex and region filters, advance a page, then narrow to one result. Clear filters. | Rows respect both filters. The single result is reachable without paging backwards. Clearing restores the original total. |
| [ ] C03 | Submit blank registration. Fill it in stages, leaving guardian name, NIK or phone empty in turn. | Missing fields are identified and reachable. No incomplete child is saved. |
| [ ] C04 | Try 15 digits and pasted letters in both NIK fields. Then use 16 digits. | Invalid values are filtered or rejected. A valid 16-digit value passes format validation. Only the child NIK may be blank. |
| [ ] C05 | Select a village, change its parent district, then turn off Guardian region same as child. Try saving before completing the guardian region. | The old village cannot remain under the new district. A separate guardian village is required until the same-region option is restored. |
| [ ] C06 | Use staff assigned to one Posyandu, then one Puskesmas with several villages. Open registration for each. | Posyandu preselects all four region levels. Puskesmas fills the first three and lets staff choose a village. |
| [ ] C07 | Type a unique name and use Android Back with the keyboard closed. Choose Keep Editing, then repeat and Discard. | The first choice preserves input. Discard leaves the form and no record appears in search. |
| [ ] C08 | Register with an existing child NIK and a new guardian NIK. Choose Open Existing Child. | Duplicate warning identifies the existing MRID. The matching record opens and the roster count stays unchanged. |
| [ ] C09 | Register a different child with an existing guardian NIK. Verify the test identity and choose Link to Existing Guardian. | The app asks before linking. Both children reference the same guardian and the original profile is unchanged. |
| [ ] C10 | Edit a child's place of birth, disability and contraindication notes. Save and reopen in detail and triage. | Updated details persist. Triage shows the relevant warnings. MRID and visit history are unchanged. |
| [ ] C11 | Open a child without visits, then one with several visits. Expand growth, vaccine and visit information. | Empty sections explain missing data. Populated sections match known dates, measurements, dose numbers and visit status. |
| [ ] C12 | Open KMS Fullscreen. Check QR and barcode. Return and tap Download PNG. | Both codes belong to the displayed MRID. Save succeeds in the app-specific Downloads folder. If accessible, open the PNG and check readability and a filename without patient details. |
| [ ] C13 | Deny camera access on first Use Camera. Look up a known ID manually. Grant camera access in Android Settings and retry. | Denial explains manual entry. Manual lookup works. After permission is granted, camera preview starts. |
| [ ] C14 | On another screen show a known KMS QR, then a different child's Code 128 barcode. Hold each steady for several seconds, using New Scan between them. | Each scan gives one correct result. The second child replaces the first. No repeated navigation or mixed details. |
| [ ] C15 | Start camera, background the app, return, then tap Stop Camera and switch tabs. | Scanning can resume or restart. Once stopped, no further codes trigger lookups and camera use ends. |
| [ ] C16 | Paste a valid KMS URL, then use New Scan with an unknown MRID online. Select a recent child afterward. | The URL resolves to the correct child. An unknown ID shows Child Record Not Found without stale details. Recent selection loads the chosen child. |

## D. Visit form and record integrity

Use a fresh draft for each independent check. Numeric limits below test the app's input rules. Keep boundary values out of committed records.

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] D01 | Open a child whose region matches one assigned facility. Check the default. Change the date to one with different known recommendations and mark it estimated. | The matching facility is preselected. Recommendations refresh for the chosen date. Saving and reopening preserves the date and estimate flag. |
| [ ] D02 | Try temperatures 29.9, 30, 45 and 45.1 °C, then blank. | Only 29.9 and 45.1 produce range errors. Blank is allowed. |
| [ ] D03 | Enable growth. Leave weight and height blank, then try weight 0.4, 0.5, 200, 200.1 kg and height 29, 30, 250, 251 cm. | Both fields are required when enabled. Weight accepts 0.5–200 and height accepts 30–250 inclusive. Outside values block saving. |
| [ ] D04 | With valid weight and height, try head circumference blank, 19, 20, 100 and 101 cm. | Blank, 20 and 100 pass. 19 and 101 fail. |
| [ ] D05 | Select a recommended dose, deselect it and select again. Enter a lot number. Add the same vaccine and dose number through Add Other Vaccine. | Selection count and rows follow each tap. Duplicate dose blocks saving. Removing the duplicate keeps the original lot number. |
| [ ] D06 | On a child with no prior immunizations, open KIPI. Then use one with a prior dose, add an event, select that dose and reaction, add notes and save a draft. | The first child has a clear empty state. The second draft retains the correct prior dose, reaction and notes after reopening. |
| [ ] D07 | On a test child with one due dose, select it, enter a lot and tap Save & Commit Visit. Cancel, verify input, then confirm once. Refresh detail and Overdue. | Cancel creates no committed visit. Confirmation records the dose once with its lot and date. It no longer appears as outstanding. Other overdue doses remain. |

## E. Dashboard, outreach and Posyandu schedules

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] E01 | Refresh Dashboard. Compare totals and recent children against test records in the same account scope. Open quick actions. | Counts agree with the fixture. Recent records open the right child. Scan, registration, outreach and schedules open their intended screens. |
| [ ] E02 | In Overdue, search by name and MRID. Combine overdue duration, vaccine, facility and region filters. Change evaluation date across a known due date. | Results match the chosen scope and date. A dose is overdue after its due date. Clear Filters restores the broader list. |
| [ ] E03 | Compare an impossible filter combination with an account that has no overdue children. | Filtered results suggest broadening filters. A genuinely empty roster indicates no overdue children in scope. |
| [ ] E04 | Open an overdue child's details. Check missed doses, copy the guardian phone and start Record Visit. | Copied digits match the displayed contact. The visit opens for the same MRID. Back out without saving. |
| [ ] E05 | Open schedules from Dashboard. Search by facility, region and staff separately. Try Today, Upcoming, Completed and My Schedules where available. | Each list respects the filter and assigned staff. No matches gives an empty state. Clearing filters restores sessions. |
| [ ] E06 | Open a known schedule. Compare time, facility, assigned staff, attendance and vaccine preparation with the fixture. Repeat with overlapping staff assignments. | Counts agree with the fixture. The overlapping session identifies the affected staff and conflicting assignment. |
| [ ] E07 | Search the eligible list by MRID and apply service status, urgency and vaccine filters. Clear them. | Only matching children and relevant status information appear. Filtering leaves session totals unchanged. Clearing restores the eligible list. |

## F. Offline field work and synchronization

First sign in online, run Sync Now and verify a known child is cached. Use a second device for F05 with a valid MRID created after the first device went offline.

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] F01 | With Wi-Fi on, tap Work Offline. Cancel, then repeat and confirm. Edit a cached child and save. | Cancel stays online. Confirm pauses automatic sync. The edit is visible locally and pending in Sync & Conflicts. The second device still shows the old value. |
| [ ] F02 | Disable Wi-Fi and mobile data. Force-stop and reopen while still offline. Search for that child and inspect the queue. | The cached session opens with an offline indication. The edit survives restart. Unavailable online eligibility is explained. |
| [ ] F03 | Still offline, register a uniquely named child, add a visit draft to that child and queue its commit. Inspect the queue. | The child is marked provisional. Visit operations stay associated with that child. Work awaiting registration is retained. |
| [ ] F04 | With pending changes, tap Sign Out and cancel. Restore network access, choose Go Online and Sync Now. Refresh on both devices. | The sign-out warning shows pending work. Cancel preserves it. Sync clears successful items. The edit, one new child and one committed visit appear under the correct identities on both devices. |
| [ ] F05 | Disconnect again. Enter the uncached valid MRID in Scanner. Choose Record Walk-in Visit, save a test visit and reconnect. | The app explains the cache miss and shows the entered MRID on the walk-in. After sync the visit belongs to that existing child. No duplicate child is created. |
| [ ] F06 | Disable all network connections without choosing Work Offline. Queue an edit. Reconnect, tap Sync Now repeatedly and refresh. | The app reports lost connectivity. The queue survives. Only one edit reaches the server and the final pending count is zero. |
| [ ] F07 | Queue a disposable offline registration with a linked visit. Open Discard Local Change for the registration, cancel, then repeat and confirm on test data only. | The warning names the child and linked visit count. Cancel keeps both. Confirm removes both locally. Neither appears on the server after sync. |

## G. Controlled failures and conflicts

Use isolated test data. Keep device A offline while device B creates the competing server change. Reconnect A and open **Sync & Conflicts → Resolve Conflict**. Use a fresh record per case.

| Pass | Task | Expected result |
| --- | --- | --- |
| [ ] G01 | Edit the same child on both devices. Save B first. On A choose Keep Mine for one field and Keep Server for another, then Save & Resubmit. | Both versions are visible before submission. Both devices converge on the selected values and the conflict clears. |
| [ ] G02 | Register the same fictional child NIK on A and B. Add a visit on A. Resolve by linking to B's record. | Linking requires same-child confirmation. The queued visit attaches once to the existing MRID. No duplicate child remains. |
| [ ] G03 | Repeat the NIK collision for two different test children. Choose Edit NIK & Resubmit with 15 digits, then an unused 16-digit NIK. | The short NIK is blocked. The correction creates a separate child and leaves the original untouched. |
| [ ] G04 | Register different children on A and B with the same guardian NIK. Resolve once by linking the same guardian and in a separate run by correcting the NIK. | Linking reuses the guardian. Correction keeps the profiles distinct. Both children retain their own identities. |
| [ ] G05 | Queue two doses on A. Record one of them on B. On A remove only the duplicate and resubmit. | The conflict identifies the duplicate or asks which dose to remove. Any linked KIPI removal is disclosed before confirmation. The unrelated dose survives and the repeated dose appears only once. |
| [ ] G06 | Edit a cached draft on A while B commits it. Reconnect A. | A explains that the visit is already committed. The server visit remains locked and unchanged. A cannot overwrite it or create a second visit. |
| [ ] G07 | Have the test server delay a visit save past timeout after accepting it. Choose Retry. Repeat separately with Save to Sync Outbox and sync. | Each attempt offers recovery. Each run ends with exactly one server visit in the requested draft or committed state. Verify on B. |
| [ ] G08 | With pending edits on A, have the administrator expire its session and prevent refresh. Reconnect and try sync. Sign back in as the original user. | Sync pauses and sign-in is required. Pending work survives and can sync under the original account. |
| [ ] G09 | Repeat G08 but try a different account before syncing. Cancel the discard prompt and return as the original user. | A warning prevents silent loss or transfer. The other account cannot see the original clinical records. Original pending work remains recoverable. |
| [ ] G10 | Have the test server fail a roster or schedule request while the device stays online. Restore the endpoint and tap Retry. | A readable error or clearly identified cached view replaces loading. Retry loads current data. No raw response, stack trace or endless spinner appears. |
| [ ] G11 | On a disposable build configured to fail local database opening, launch, tap Retry, then open Reset Local Data and cancel. Restore access and retry. | Recovery warns about unsynced data. Cancellation leaves storage intact. A successful retry restores access without losing pending work. |

## Finish and report

Return online, sync, and confirm **All Synced**. Verify the final child and visit counts independently, sign out, and restore Android font and network settings. Remove test exports from the device.

For each failure record the case ID, build, device, connectivity, exact steps, expected result, actual result and reproducibility. Attach only redacted evidence. Flag wrong-child data, cross-account exposure, lost pending work, duplicate committed doses or editable committed visits immediately. Stop using the affected fixture until the failure is documented.
