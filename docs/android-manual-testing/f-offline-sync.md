# F. Offline field work and synchronization

[Setup and section index](README.md) · [Next section](g-failures-conflicts.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → F → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **Devices** — Sign in online as Field on A and Peer on B. Keep B online. Verify both can open the same editable village A child. On A run Sync Now, check that the queue is empty and confirm the child opens offline. Return online before F01.
- **F01–F04** — Run these in order. Record the original field value _____ and planned edit _____. Prepare an unused guardian NIK, phone and unique child name for F03. Compare by MRID on B after refreshing from the server.
- **F05** — Disconnect A first. Only then register another village A child on B. Copy its server MRID _____ to A manually while A remains offline. This prevents an earlier sync from caching the child.
- **F06–F07** — Start F06 online with an empty queue. After F06 finishes syncing, go offline again before F07. Use a separate disposable name and unused guardian NIK so the discarded registration can be checked independently.

## F01 — Pause synchronization manually

1. Keep both devices online. On A tap **Work Offline**, cancel and check the online state.
2. Repeat and confirm. Leave Wi-Fi enabled and verify manual offline mode.
3. Edit the cached child's place of birth on A and save. Reopen the record and inspect **Sync & Conflicts**.
4. Refresh the same MRID on B and compare the field with the original value.

- [ ] **Pass** — Cancel stays online. Confirm pauses automatic sync. The edit is visible locally and pending in Sync & Conflicts. The second device still shows the old value.

## F02 — Restore pending work after restart

1. Keep A in manual offline mode. Disable Wi-Fi and mobile data and force-stop AlDol.
2. Reopen without reconnecting. Check the session and connectivity indicator.
3. Find the F01 MRID and verify the edit. Check online eligibility information and the pending queue.

- [ ] **Pass** — The cached session opens with an offline indication. The edit survives restart. Unavailable online eligibility is explained.

## F03 — Queue a dependent visit

1. On A remain disconnected. Register the prepared child in village A with the unused guardian NIK.
2. Open the provisional record and tap **Record Visit**. Enter valid growth data and save as draft.
3. Open that draft in the timeline and confirm **Commit Visit** while offline.
4. Inspect the queue and record the provisional name, linked visit and pending status for F04.

- [ ] **Pass** — The child is marked provisional. Visit operations stay associated with that child. Work awaiting registration is retained.

## F04 — Sync the child and visit together

1. On A try **Sign Out**. Read the pending-work warning and cancel. Check the queue still contains the edits.
2. Restore network access. Choose **Go Online** and **Sync Now**. Wait for the queue to settle.
3. Refresh the F01 child on B and compare the edited value. Search for the F03 name on both devices.
4. Compare the assigned MRID, count matching children and check the committed visit and growth data on both devices.

- [ ] **Pass** — The sign-out warning shows pending work. Cancel preserves it. Sync clears successful items. The edit, one new child and one committed visit appear under the correct identities on both devices.

## F05 — Record an uncached walk-in

1. Disconnect A. On B register a new child and verify its server MRID. Keep A offline.
2. Enter that MRID in Scanner on A. Inspect the cache-miss message and tap **Record Walk-in Visit**.
3. Check the MRID on the form. Enter valid growth values and save the visit. Note the selected visit state.
4. Reconnect A and sync. Refresh B's record by MRID, compare the visit and search for duplicate children.

- [ ] **Pass** — The app explains the cache miss and shows the entered MRID on the walk-in. After sync the visit belongs to that existing child. No duplicate child is created.

## F06 — Recover from signal loss

1. Confirm A is online and **All Synced**. Disable both network connections without selecting Work Offline.
2. Wait for the offline indication. Change a cached child's place of birth to a unique value and save.
3. Verify the queued edit. Restore connectivity and tap **Sync Now** repeatedly while available.
4. Refresh B and inspect the server's update history with the administrator. Compare the saved value, number of applied edits and remaining queue count.

- [ ] **Pass** — The app reports lost connectivity. The queue survives. Only one edit reaches the server and the final pending count is zero.

## F07 — Discard a registration and its visit

1. Take A offline. Register a disposable child and save a linked visit draft.
2. In **Sync & Conflicts** choose **Discard Local Change** on the registration. Compare the name and linked count with the test data.
3. Cancel and verify both records remain. Repeat and confirm **Discard** for this test child only.
4. Check the local roster and queue. Reconnect, sync and search on B for the disposable identity and visit.

- [ ] **Pass** — The warning names the child and linked visit count. Cancel keeps both. Confirm removes both locally. Neither appears on the server after sync.

[Setup and section index](README.md) · [Next section](g-failures-conflicts.md)
