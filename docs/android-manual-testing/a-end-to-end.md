# A. Basic end-to-end run

[Setup and section index](README.md) · [Next section](b-account-navigation.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → A → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **Account and device** — Start online with a fresh test installation and Field credentials. Verify the assigned Posyandu is available for visits.
- **Registration** — Prepare a unique child name, birth date, sex, village A, fictional guardian name, unused 16-digit guardian NIK and phone. Check the name and guardian NIK are absent on the server. Leave child NIK blank for this run.
- **Baseline** — Record the roster count _____ and today's visit date _____. After A03 write down the generated MRID _____. After A08 verify one committed visit for that MRID on the server.

Run in order. Use the same child through A10.

## A01 — Fresh launch

1. Confirm Android has internet access and the test server responds.
2. Launch AlDol from the app drawer without signing in.
3. Wait for startup to finish and inspect the first screen for previous user information.

- [ ] **Pass** — Startup finishes at Sign In. No child or previous account details appear.

## A02 — Verify staff access

1. Enter Field's email and password and tap **Sign In**.
2. Open **Profile** and compare the name, role and facility list with the staff detail page.
3. Return to **Dashboard** and wait for each section to finish loading.

- [ ] **Pass** — The name, role and assigned facilities match the account. Dashboard finishes loading and shows counts or explicit empty states.

## A03 — Register the child

1. On Dashboard tap **Register Child** and enter the prepared name, birth date and sex.
2. Leave child NIK empty. Check the province, regency or city, district and village A, filling any missing selections.
3. Enter the guardian's name, unused NIK and phone. Keep **Guardian region same as child** selected.
4. Submit once. Find the unique name in **Children** and record the MRID from the child record.
5. Compare the roster count with the baseline and check the guardian on the server.

- [ ] **Pass** — Registration succeeds. One child appears in Children. The child has an MRID and the correct guardian.

## A04 — Verify the saved identity

1. Clear the Children search and enter the full A03 MRID.
2. Open the matching row. Compare the name, birth date, sex, village and guardian with A03.
3. Copy the MRID from the KMS card. Paste it into the search field and compare every character with the recorded ID.

- [ ] **Pass** — All details match A03. The copied ID matches the displayed ID exactly.

## A05 — Look up a KMS card

1. Open **Scanner** and paste the copied MRID into manual lookup.
2. Submit using the keyboard. Compare the triage name and MRID with A03.
3. Tap **Open Full Record** and check both identifiers again.

- [ ] **Pass** — Triage and the full record show the same child and MRID.

## A06 — Save a growth draft

1. From the A05 record tap **Record Visit**. Verify the child, Field's Posyandu and today's date.
2. Enable **Growth Measurement**. Enter 8.2 kg and 70 cm.
3. Tap **Save as Draft** once and return to the visit timeline.
4. Open the new entry and check its measurements, status and available actions.

- [ ] **Pass** — One editable draft appears in the visit timeline. It has no committed status.

## A07 — Update the same draft

1. Tap **Edit Draft** on A06. Verify 8.2 kg and 70 cm.
2. Replace only the weight with 8.4 kg and save the draft.
3. Refresh the timeline, count entries and reopen the draft. Compare both measurements and return without changes.

- [ ] **Pass** — The same draft shows 8.4 kg and 70 cm. There is no second visit.

## A08 — Commit once

1. Tap **Commit Visit** on A07. Read the warning and cancel.
2. Check **Edit Draft** is still available. Tap **Commit Visit** again and confirm once.
3. Refresh the timeline and check the status and editing controls.
4. Open growth history and compare the date, 8.4 kg and 70 cm with the backend entry.

- [ ] **Pass** — Cancel leaves the draft editable. Confirmation produces one locked, committed visit. Growth history shows the final measurement on the visit date.

## A09 — Restore the session

1. Open **Sync & Conflicts** and verify **All Synced**.
2. In Android Settings open Apps → AlDol → Force stop. Leave storage intact.
3. Relaunch online, open **Children** and search by A03 MRID.
4. Count committed visits and compare the latest measurements with A08.

- [ ] **Pass** — A valid session returns to Dashboard. The child and single committed visit persist.

## A10 — End the session

1. Open **Profile**, tap **Sign Out** and confirm if prompted.
2. At Sign In press Android Back. Reopen AlDol from recent apps if it closed.
3. Force-stop and launch again. Check whether any child or dashboard data appears before signing in.

- [ ] **Pass** — Sign In remains required. Back and relaunch cannot reveal the previous clinical screens.

[Setup and section index](README.md) · [Next section](b-account-navigation.md)
