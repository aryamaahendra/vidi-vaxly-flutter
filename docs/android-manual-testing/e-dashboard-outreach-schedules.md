# E. Dashboard, outreach and Posyandu schedules

[Setup and section index](README.md) · [Next section](f-offline-sync.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → E → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **E01–E04** — Sign in as Field. Record current dashboard totals and recent MRIDs after earlier tests. Prepare an overdue child with a guardian phone and a known vaccine due date. Choose evaluation dates on and after that date. Verify the Empty account has zero results with filters cleared. Switch back to Field after E03.
- **E05** — As admin, open Schedules (`/dashboard/schedules`). Prepare past, today and future Posyandu sessions using the test server's calendar date. Include one assigned to Field and one assigned only to Peer. Record which sessions Field can see and which belong in My Schedules.
- **E06** — Assign the same staff member to two different Posyandu on the same day, for example 09:00–10:00 and 09:30–10:30. The backend rejects overlapping slots at the same facility. Record both session IDs and the shared staff name.
- **E06–E07** — For a known session, prepare eligible children with different service statuses and vaccine needs. Include a child served at the session and one still awaiting service. Record expected attendance _____, eligible MRIDs _____ and vaccine quantities _____ before filtering.

## E01 — Reconcile Dashboard

1. Refresh Dashboard as Field and wait for all sections to finish loading.
2. Compare each total with the backend snapshot. Open each recent child and check its MRID before returning.
3. Open Scan KMS Card, Register Child, Overdue Follow-up and schedules one at a time. Verify each destination and return without saving.

- [ ] **Pass** — Counts agree with the fixture. Recent records open the right child. Scan, registration, outreach and schedules open their intended screens.

## E02 — Filter by due date

1. Open Overdue and search for the prepared name. Clear it and repeat with the MRID.
2. Choose the matching vaccine, facility, region and overdue duration. Compare the remaining rows with the expected group.
3. Clear the duration restriction. Set the evaluation date to the due date and check the target dose.
4. Advance one day and check that same dose again. Clear all filters and search text.

- [ ] **Pass** — Results match the chosen scope and date. A dose is overdue after its due date. Clear Filters restores the broader list.

## E03 — Distinguish two empty states

1. As Field verify there are overdue results with no filters.
2. Apply the prepared combination that matches none. Record the message and clear filters to restore results.
3. Sign in as Empty and open Overdue with no filters or search. Compare the message with the previous one.
4. Return to Field for E04.

- [ ] **Pass** — Filtered results suggest broadening filters. A genuinely empty roster indicates no overdue children in scope.

## E04 — Contact and start follow-up

1. Open the known overdue row. Compare each missed vaccine and dose with the backend record.
2. Copy the guardian phone. Paste into an empty search field, compare the digits and clear the field.
3. Reopen the same row, tap **Record Visit** and verify the name and MRID. Back out without saving.

- [ ] **Pass** — Copied digits match the displayed contact. The visit opens for the same MRID. Back out without saving.

## E05 — Find assigned schedules

1. Open schedules from Dashboard. Note the unfiltered session list.
2. Search by facility, region and staff separately. Clear the query between searches and compare session IDs.
3. Try a nonexistent term and then clear it. Check Today, Upcoming and Completed separately against the prepared dates.
4. Enable **My Schedules** where available. Compare Field's assignments with the Peer-only session, then reset filters.

- [ ] **Pass** — Each list respects the filter and assigned staff. No matches gives an empty state. Clearing filters restores sessions.

## E06 — Verify attendance and conflicts

1. Open the prepared session by facility and date. Compare start and end times and each assigned staff member.
2. Compare attendance and vaccine preparation counts with the baseline.
3. Open the overlapping session. Compare the named staff member, other facility and time with the schedule pair recorded by the administrator.

- [ ] **Pass** — Counts agree with the fixture. The overlapping session identifies the affected staff and conflicting assignment.

## E07 — Filter eligible children

1. Open the prepared session and note attendance, eligible count and vaccine totals.
2. Search eligible children by the known MRID and verify the row. Clear the search.
3. Apply service status, urgency and vaccine filters one at a time, checking each result against the prepared list.
4. Clear all filters. Compare the restored list and session totals with the initial values.

- [ ] **Pass** — Only matching children and relevant status information appear. Filtering leaves session totals unchanged. Clearing restores the eligible list.

[Setup and section index](README.md) · [Next section](f-offline-sync.md)
