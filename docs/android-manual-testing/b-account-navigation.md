# B. Account, navigation and Android behavior

[Setup and section index](README.md) · [Next section](c-children-kms-scanning.md)

**Before testing**

On the dedicated QA server, open **Development → Manual Testing → B → Prepare** as the test admin. Keep the run reference open. [Account and device setup](README.md#manual-testing-menu).

- **B01–B03** — Start signed out with Field credentials and a working connection. Have one deliberately incorrect password ready. Sign out after B02 so B03 starts without a session.
- **B04–B08** — Use Field with a visible child in village A. Record the child's name, MRID and a dated visit with vaccine and notes for the language check. Prepare a resizable emulator and note the original Android font size, theme and language. Restore settings after B08 and discard the unfinished form.
- **B09** — Sign out and use Unassigned. Confirm the backend still lists zero assignments. Have a known test MRID for manual lookup. Record which entry points are reachable if the roster is empty.

## B01 — Validate credentials

1. At Sign In leave both fields empty and submit. Inspect both errors.
2. Enter `qa@` and a five-character test password. Submit and check each field again.
3. Tap the password visibility icon, compare the text, then tap again to hide it.

- [ ] **Pass** — Required and format errors appear. Passwords under six characters are rejected. The toggle preserves the text and hides it again.

## B02 — Recover from a failed login

1. Enter Field's email and a deliberately wrong password of at least six characters.
2. Submit once. Wait for the error and verify the form remains usable.
3. Enter the correct password and tap **Sign In** twice quickly.
4. After Dashboard opens, press Back once and check for a duplicate Dashboard. Reopen and sign out for B03.

- [ ] **Pass** — The first attempt shows a readable error and allows correction. The second opens one Dashboard without stacked screens.

## B03 — Sign in after reconnecting

1. Confirm Sign In is visible. Turn off Wi-Fi and mobile data.
2. Submit valid Field credentials. Wait for the error and verify the form is available again.
3. Restore the connection, re-enter any cleared fields and submit once.

- [ ] **Pass** — Offline sign-in fails clearly and stays on Sign In. Valid credentials work after reconnection.

## B04 — Navigate and return

1. Starting on Dashboard, open Scanner, Children, Overdue and Profile in order.
2. At each stop compare the selected destination with the page content.
3. Return to Children, open the prepared MRID and press Android Back once. Check the page and selection.

- [ ] **Pass** — Each destination displays its own content and selection. Back returns from the child to the roster.

## B05 — Switch languages

1. In Profile select English. Note a visit date, status and original data on the prepared record.
2. Submit an empty registration to see validation. Enter a name and press Back to view the discard confirmation. Discard the test input.
3. Select Bahasa Indonesia and repeat the same record, validation and dialog checks. Compare the original data character by character.
4. Relaunch and inspect Profile before restoring the preferred language.

- [ ] **Pass** — The selected language persists. UI labels use one language. Names, Wilayah, facilities, vaccines, reaction names, notes and IDs remain unchanged.

## B06 — Switch themes

1. Choose the light theme in Profile. Open a registration, trigger required errors and inspect selected and disabled controls.
2. Inspect a visit status badge. Switch to dark theme and repeat the same checks.
3. Relaunch and check the theme in Profile and the appearance of the record.

- [ ] **Pass** — The chosen theme persists. Text, selected controls and disabled states remain distinguishable.

## B07 — Check four window widths

1. Set the test window to 400 logical px wide. Check the navigation type and open all five destinations.
2. Open Children, a registration form and its discard dialog after entering a name. Scroll to the last action and discard.
3. Repeat both checks at 700, 1000 and 1400 logical px. Record the width and screen of any clipping.

- [ ] **Pass** — Bottom navigation below 600 changes to a sidebar at 600 and above. All five destinations remain accessible. No clipped actions or overflow stripes.

## B08 — Keep form input through interruptions

1. Set Android font size to maximum. Open Register Child and enter a unique name and guardian phone.
2. Focus the last editable field, type a recognizable value and rotate with the keyboard open.
3. Scroll to the submit action, dismiss the keyboard and press Home.
4. Resume AlDol. Compare each entered field, discard the form and restore font size and orientation.

- [ ] **Pass** — Entered data stays with the correct fields. Labels wrap and the submit button is reachable. No crash or accidental submission.

## B09 — Block visits without assignments

1. Verify the queue is empty. Sign out and sign in as Unassigned.
2. Check Profile and Dashboard for the missing assignment explanation.
3. Look up the known MRID in Scanner, then open its full record if available. Check **Record Visit** in both views.
4. Check the same action from any visible Overdue row. Try each enabled entry point and inspect the queue afterward.

- [ ] **Pass** — Missing assignment is explained. Visit creation is disabled or blocked at each entry point. No visit is queued.

[Setup and section index](README.md) · [Next section](c-children-kms-scanning.md)
