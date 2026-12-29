# C. Children, KMS and scanning

[Setup and section index](README.md) · [Next section](d-visits.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → C → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **C01–C02** — Use District. Prepare at least 18 visible children for the default 15-row page, with both sexes and both villages represented. Ensure one sex and village combination spans two pages. Record the expected filtered total _____ and a unique search term _____.
- **C03–C07** — Prepare two districts with selectable villages, valid fictional registration details and unused NIKs. For C06 open a new form as Field, then sign out and repeat as District. Return to District for C07.
- **C08–C11** — Prepare a child with a known 16-digit child NIK, MRID, guardian NIK and several visits. Record the guardian profile, visit dates, growth values and doses. Prepare a second child without visits. Use a new guardian NIK for C08 and a new child identity for C09. Use an editable test record for C10.
- **C12–C16** — Confirm both MRIDs open online. Display their KMS cards on another screen. Prepare a valid KMS link and an unused MRID in the same format. Ensure the phone has free storage and reset camera permission to ask on first use.

## C01 — Search the roster

1. Open Children as District. Clear filters and note the total.
2. Search by a partial name and compare the matching MRID. Clear the query.
3. Repeat separately with the known child NIK and full MRID.
4. Enter a unique nonexistent name, inspect the empty state and clear the search. Compare the total.

- [ ] **Pass** — Each known search includes the correct child. No matches gives an empty state. Clearing restores the roster.

## C02 — Reset pagination when narrowing results

1. Select the prepared sex and village filters. Compare the total and visible rows with the backend list.
2. Go to page two and verify the same filters still apply.
3. Search for a unique matching child from page one without changing pages manually.
4. Clear search and both filters. Check the full roster count.

- [ ] **Pass** — Rows respect both filters. The single result is reachable without paging backwards. Clearing restores the original total.

## C03 — Require guardian details

1. Open Register Child and submit an empty form. Scroll through the validation errors.
2. Complete the child section and region. Supply guardian NIK and phone only, then submit.
3. Fill the name, clear guardian NIK and submit again. Restore NIK, clear phone and submit once more.
4. Check the missing field each time. Discard and search for the unique child name.

- [ ] **Pass** — Missing fields are identified and reachable. No incomplete child is saved.

## C04 — Validate both NIK fields

1. Complete a registration except for child NIK. Use a valid guardian NIK.
2. Enter 15 digits in child NIK and attempt submission. Paste letters and inspect the accepted text.
3. Enter 16 digits and move focus away. Clear child NIK and repeat the invalid inputs in guardian NIK, including blank.
4. Restore 16 guardian digits and check validation. Discard without submitting a valid form. Use A03 to verify optional child NIK.

- [ ] **Pass** — Invalid values are filtered or rejected. A valid 16-digit value passes format validation. Only the child NIK may be blank.

## C05 — Reset dependent regions

1. Complete a registration through village A using District.
2. Select another district and inspect the village field before choosing a new village.
3. Turn off **Guardian region same as child**. Complete the guardian details but leave its village unset and submit.
4. Check the error, select the guardian village and then re-enable the shared region. Discard the form.

- [ ] **Pass** — The old village cannot remain under the new district. A separate guardian village is required until the same-region option is restored.

## C06 — Compare facility defaults

1. Sign in as Field and open a fresh registration. Record all four region selections before touching them.
2. Close the form and sign out. Sign in as District and open a new registration.
3. Compare the first three levels with the Puskesmas address and open the village selector. Check both villages are available.

- [ ] **Pass** — Posyandu preselects all four region levels. Puskesmas fills the first three and lets staff choose a village.

## C07 — Cancel and discard changes

1. Enter a unique child name and dismiss the keyboard.
2. Press Android Back and choose **Keep Editing**. Compare the name with the original input.
3. Press Back again, choose **Discard** and search Children for that name.

- [ ] **Pass** — The first choice preserves input. Discard leaves the form and no record appears in search.

## C08 — Detect a duplicate child

1. Record the existing MRID and roster count. Start a registration with that child's NIK and a new guardian NIK.
2. Complete the remaining required fields and submit once. Compare the duplicate warning's MRID with the original.
3. Tap **Open Existing Child**. Verify the opened record and refresh the roster count.

- [ ] **Pass** — Duplicate warning identifies the existing MRID. The matching record opens and the roster count stays unchanged.

## C09 — Reuse an existing guardian

1. Note the existing guardian's profile and linked child. Register a different child with a unique identity.
2. Use the existing guardian NIK and matching guardian information. Submit and review the proposed profile.
3. Choose **Link to Existing Guardian** only after matching the identity.
4. Open both children and compare the backend guardian reference and original profile values.

- [ ] **Pass** — The app asks before linking. Both children reference the same guardian and the original profile is unchanged.

## C10 — Edit clinical warnings

1. Record the editable child's MRID and visit history. Open the child editor.
2. Change place of birth, disability information and contraindication notes to distinct test values. Save once.
3. Refresh and reopen the child. Compare all three fields.
4. Look up the MRID in Scanner. Check triage warnings and compare the full visit history with the baseline.

- [ ] **Pass** — Updated details persist. Triage shows the relevant warnings. MRID and visit history are unchanged.

## C11 — Compare empty and populated histories

1. Open the child without visits. Inspect growth, immunization and visit sections.
2. Return to Children and open the child with known visits.
3. Expand the same sections. Compare dates, measurements, vaccine names, dose numbers and visit states against the server.

- [ ] **Pass** — Empty sections explain missing data. Populated sections match known dates, measurements, dose numbers and visit status.

## C12 — View and export KMS

1. Open the prepared child's KMS card, record the MRID and tap **Fullscreen**.
2. Inspect the QR and barcode. Use a second scanner to compare both with the recorded MRID.
3. Exit fullscreen and tap **Download PNG**. Note the reported save location.
4. Where Android permits access, open the saved PNG and check both codes and the filename.

- [ ] **Pass** — Both codes belong to the displayed MRID. Save succeeds in the app-specific Downloads folder. If accessible, open the PNG and check readability and a filename without patient details.

## C13 — Handle camera denial

1. Open Scanner, tap **Use Camera** and deny the Android permission request.
2. Read the guidance. Enter the known MRID manually and check the result.
3. In Android app permissions allow camera use for AlDol. Return to Scanner, tap **New Scan** if necessary and start the camera.

- [ ] **Pass** — Denial explains manual entry. Manual lookup works. After permission is granted, camera preview starts.

## C14 — Scan two different children

1. Display the first child's KMS QR on another screen. Start the camera and hold the code steady for several seconds.
2. Count result screens and compare the first MRID. Move the QR out of view.
3. Tap **New Scan**, restart the camera if needed and present the second child's Code 128 barcode.
4. Hold it steady and check the name, MRID and number of navigations again.

- [ ] **Pass** — Each scan gives one correct result. The second child replaces the first. No repeated navigation or mixed details.

## C15 — Pause and stop scanning

1. Start the camera with no code in view. Press Home and reopen AlDol.
2. Check the preview and restart if prompted. Tap **Stop Camera**.
3. Present a valid code, switch to Children and return to Scanner. Check for unexpected lookups and the Android camera indicator.

- [ ] **Pass** — Scanning can resume or restart. Once stopped, no further codes trigger lookups and camera use ends.

## C16 — Recover from an unknown ID

1. While online paste a known KMS link into manual lookup and submit. Check the MRID.
2. Tap **New Scan**, enter the unused MRID and submit. Inspect the error and any remaining child details.
3. Return to the recent list and select the first child. Compare the displayed identity with the original link.

- [ ] **Pass** — The URL resolves to the correct child. An unknown ID shows Child Record Not Found without stale details. Recent selection loads the chosen child.

[Setup and section index](README.md) · [Next section](d-visits.md)
