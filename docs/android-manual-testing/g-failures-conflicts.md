# G. Controlled failures and conflicts

[Setup and section index](README.md) · [Finish and report](README.md#finish-and-report)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → G → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **G01–G06** — Use Field on A and Peer on B. Verify both have access to the same test records. Start each case with a fresh record and empty queues. Sync A, disconnect it, make the local change, then save the competing change online on B. Confirm B's change reached the server before reconnecting A. Run Sync Now and inspect **Sync & Conflicts → Resolve Conflict** where offered.
- **G01** — Pick two editable fields. Record the original values and give each device distinct replacements for both fields so each choice can be verified.
- **G02–G04** — Reserve unused fictional 16-digit NIKs. For G02 and G03 share only the child NIK across devices and use different guardian NIKs. For G04 use distinct child NIKs and share only the guardian NIK. Prepare spare unused NIKs for corrections and a fresh pair for the second G04 run.
- **G05–G06** — Prepare a child eligible for two distinct doses and record both vaccine and dose numbers. For G06 create a server draft and verify both devices can open the same draft before disconnecting A.
- **G07** — Start online. Arrange a test server or proxy that can hold the response to a successful visit save beyond the app's 10-second receive timeout. Confirm the write succeeded on the server. Restore normal responses before recovery. Use separate records for Retry and Save to Sync Outbox.
- **G08–G09** — Queue an offline edit on A. Have the administrator invalidate A's session while leaving Field able to sign in again. Keep Other credentials ready for G09. Repeat with a new pending edit for each case.
- **G10** — Start online. Arrange a temporary error for just the test device's children or schedule list request. Keep sign-in and connectivity checks working. Record the expected list before enabling the error.
- **G11** — Use a disposable installation with a reversible database-open failure and known local test data. Verify a normal launch first. Do not simulate the fault by deleting storage.

Restore each fault before the next case. If the environment lacks a required control or special build, mark only the affected case **Blocked** and record what was missing.

## G01 — Merge two conflicting fields

1. On offline A change both prepared fields and save. On online B save different values for both fields on the same MRID.
2. Reconnect A and sync. Open **Resolve Conflict** and compare Mine and Server with the recorded values.
3. Choose **Keep Mine** for the first field and **Keep Server** for the second. Review the merged values and tap **Save & Resubmit**.
4. Refresh both devices and compare each field. Check the queue on A.

- [ ] **Pass** — Both versions are visible before submission. Both devices converge on the selected values and the conflict clears.

## G02 — Link a duplicate child and its visit

1. On offline A register the fictional child with the reserved child NIK. Add a linked growth draft.
2. On B register the same child with that child NIK and a different unused guardian NIK. Record the server MRID.
3. Reconnect A, sync and open the duplicate conflict. Compare both identities before choosing **Link to Existing Child**.
4. Confirm the same-child prompt, sync and search by NIK on B. Count matching children and visits under B's MRID.

- [ ] **Pass** — Linking requires same-child confirmation. The queued visit attaches once to the existing MRID. No duplicate child remains.

## G03 — Correct a child NIK

1. On offline A and online B register two distinct test children with the same child NIK and different guardians. Record B's MRID.
2. Reconnect A, sync and open **Edit NIK & Resubmit** in the conflict.
3. Try 15 digits first. Check the error and confirm the pending entry remains.
4. Enter the spare unused 16-digit NIK and resubmit. Search both NIKs on B and compare names and MRIDs.

- [ ] **Pass** — The short NIK is blocked. The correction creates a separate child and leaves the original untouched.

## G04 — Resolve two guardian collisions

1. On offline A and online B register different children with unique child NIKs and the same fictional guardian NIK.
2. Reconnect A, sync and review the guardian conflict. Verify the guardian matches, then choose **Link Existing Guardian**.
3. Compare both guardian references on the server. Repeat with fresh children and two different guardians sharing a mistaken NIK, taking A offline first.
4. Reconnect A and sync. Choose **Update NIK & Resubmit** and enter an unused guardian NIK. Compare both children and their separate guardian profiles.

- [ ] **Pass** — Linking reuses the guardian. Correction keeps the profiles distinct. Both children retain their own identities.

## G05 — Remove only the duplicated dose

1. On offline A record both prepared doses in one visit and queue the commit. Note both lot numbers.
2. On B commit only the first dose for the same MRID. Verify it appears once on the server.
3. Reconnect A and sync. Open the dose conflict and compare vaccine names and dose numbers.
4. Select only the duplicate for removal. Review any linked KIPI warning before confirming and resubmitting.
5. Refresh the history on B. Count each dose and compare the surviving lot numbers.

- [ ] **Pass** — The conflict identifies the duplicate or asks which dose to remove. Any linked KIPI removal is disclosed before confirmation. The unrelated dose survives and the repeated dose appears only once.

## G06 — Handle a draft committed elsewhere

1. Confirm both devices show the same draft. Disconnect A, change a measurement and save the edit locally.
2. On B commit the original draft. Record the final value and visit ID.
3. Reconnect A, sync and inspect the message for the pending edit.
4. Refresh both timelines. Compare visit IDs, counts, locked status and measurements with B's committed record.

- [ ] **Pass** — A explains that the visit is already committed. The server visit remains locked and unchanged. A cannot overwrite it or create a second visit.

## G07 — Recover after a lost response

1. Record the initial visit count. Have the administrator enable the delayed response for A's next visit save.
2. On A save a draft with distinct growth values. Wait for timeout while the administrator confirms the server accepted it.
3. Restore normal responses. Choose **Retry** and compare the visit count, state and values on B.
4. Repeat on a fresh record with **Save & Commit Visit**. After the accepted request times out, restore responses and choose **Save to Sync Outbox**.
5. Sync A and refresh B. Verify one new visit in each run and check the queue.

- [ ] **Pass** — Each attempt offers recovery. Each run ends with exactly one server visit in the requested draft or committed state. Verify on B.

## G08 — Restore the original session

1. Disconnect A, edit a cached child and note the pending value. Have the administrator revoke A's session.
2. Reconnect A and try **Sync Now**. Check the sign-in requirement and verify on B that the edit has not arrived.
3. Sign back in as Field. Allow synchronization to finish or tap **Sync Now** if still pending.
4. Check the queue on A and refresh B to verify the saved value.

- [ ] **Pass** — Sync pauses and sign-in is required. Pending work survives and can sync under the original account.

## G09 — Prevent transfer to another account

1. Repeat the offline edit and session revocation from G08 with a fresh value. Reconnect and trigger sync.
2. At Sign In enter Other's credentials. Read the pending-work prompt and check for exposed child details.
3. Cancel the discard prompt without approving deletion. Sign back in as Field.
4. Sync and compare the original MRID and edit on B. Check that Field's queue clears.

- [ ] **Pass** — A warning prevents silent loss or transfer. The other account cannot see the original clinical records. Original pending work remains recoverable.

## G10 — Recover a failed list request

1. Open Children or schedules online and record one known result. Have the administrator enable the list error for A.
2. Refresh the list and wait for loading to stop. Inspect the message, cached-data indication and recovery action.
3. Restore the endpoint and have B create a matching test record or the administrator add a visible schedule.
4. Tap **Retry** or refresh the cached list. Check the new item and the original result.

- [ ] **Pass** — A readable error or clearly identified cached view replaces loading. Retry loads current data. No raw response, stack trace or endless spinner appears.

## G11 — Recover local storage without reset

1. On the disposable installation save a pending offline edit. Record its MRID and value, then close the app.
2. Enable the reversible database-open failure and launch. Tap **Retry** while the fault is active.
3. Open **Reset Local Data**, read the warning and cancel. Leave the app data intact.
4. Restore database access and retry. Reopen the cached record and check the pending value and queue before reconnecting.

- [ ] **Pass** — Recovery warns about unsynced data. Cancellation leaves storage intact. A successful retry restores access without losing pending work.

[Setup and section index](README.md) · [Finish and report](README.md#finish-and-report)
