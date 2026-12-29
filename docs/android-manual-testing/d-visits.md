# D. Visit form and record integrity

[Setup and section index](README.md) · [Next section](e-dashboard-outreach-schedules.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → D → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **D01** — Use Field with a village A child. From the server's immunization status, identify two allowed visit dates on opposite sides of a recommendation change. Record both dates and expected doses _____.
- **D02–D05** — Prepare a child with a recommended dose available in the vaccine list. Use valid values in all other fields while testing one limit at a time. Have a fictional lot number ready.
- **D06** — Prepare one child without immunizations and another with a committed prior dose. Record the prior visit date, vaccine and dose number. Verify at least one reaction type is selectable.
- **D07** — Reserve a separate child with an outstanding dose visible in Overdue. Record the MRID, vaccine, dose number, due date and any other outstanding doses. Use a fresh child or restore the test fixture before repeating this commit.

Use a fresh draft for each independent check. For D02–D04, move focus away after each entry. If validation runs only on save, tap **Save as Draft** and reopen the same draft after a successful save. Numeric limits below test the app's input rules. Keep boundary values out of committed records.

## D01 — Recalculate recommendations by date

1. Open the matching child and tap **Record Visit**. Compare the selected facility with the assigned Posyandu.
2. Choose the first prepared date and note the recommended doses. Change to the second date and wait for the list to refresh.
3. Compare both lists with the expected doses. Mark the second date estimated and add a valid growth measurement.
4. Save as draft, reopen it and check the date and estimate flag.

- [ ] **Pass** — The matching facility is preselected. Recommendations refresh for the chosen date. Saving and reopening preserves the date and estimate flag.

## D02 — Validate temperature

1. Open a fresh visit with valid growth data. Enter 29.9 °C and trigger validation.
2. Replace the value with 30, then 45, then 45.1. Check the field after each change.
3. Clear temperature and check again. Record the result for each value.

- [ ] **Pass** — Only 29.9 and 45.1 produce range errors. Blank is allowed.

## D03 — Validate weight and height

1. Enable **Growth Measurement**. Leave both required fields empty and try **Save as Draft**.
2. Set height to 70 cm. Test weights 0.4, 0.5, 200 and 200.1 kg individually.
3. Set weight to 8.2 kg. Test heights 29, 30, 250 and 251 cm individually.
4. Check the relevant error after each entry and verify an invalid pair cannot be saved.

- [ ] **Pass** — Both fields are required when enabled. Weight accepts 0.5–200 and height accepts 30–250 inclusive. Outside values block saving.

## D04 — Validate optional head circumference

1. Enable growth and enter 8.2 kg and 70 cm. Leave head circumference empty and check validation.
2. Enter 19, 20, 100 and 101 cm in turn. Check the field after each value.
3. Clear the field again and check that the previous range error clears.

- [ ] **Pass** — Blank, 20 and 100 pass. 19 and 101 fail.

## D05 — Reject duplicate doses

1. Select a recommended vaccine and note its dose number, row count and selection count.
2. Deselect it and check the counts. Select it again and enter a fictional lot number.
3. Tap **Add Other Vaccine**, choose the same vaccine and dose number, then try saving the draft.
4. Inspect the error. Remove only the added row and compare the remaining lot number with the original.

- [ ] **Pass** — Selection count and rows follow each tap. Duplicate dose blocks saving. Removing the duplicate keeps the original lot number.

## D06 — Link a KIPI event to a prior dose

1. Start a visit for the child with no immunizations. Open **KIPI Report** and inspect the prior-dose options. Leave without saving.
2. Start a visit for the child with a committed dose. Tap **Add Adverse Event**.
3. Match **Prior Dose** by vaccine, dose number and date. Choose a reaction type and enter a unique test note.
4. Save as draft. Reopen **Edit Draft** and compare the linked dose, reaction and note.

- [ ] **Pass** — The first child has a clear empty state. The second draft retains the correct prior dose, reaction and notes after reopening.

## D07 — Commit an outstanding dose

1. Find the reserved MRID in Overdue. Record its outstanding doses and start a visit.
2. Select the intended dose, enter the test lot and tap **Save & Commit Visit**.
3. Cancel and verify the dose and lot remain. Check on the server that nothing was committed.
4. Repeat and confirm once. Refresh the child timeline and compare the vaccine, dose, lot and date.
5. Refresh Overdue with the original filters and compare each previously outstanding dose.

- [ ] **Pass** — Cancel creates no committed visit. Confirmation records the dose once with its lot and date. It no longer appears as outstanding. Other overdue doses remain.

[Setup and section index](README.md) · [Next section](e-dashboard-outreach-schedules.md)
