# On-device test matrix — AppState lifecycle follow-up

## Purpose
Reproduce ordinary iOS document-permission lifecycle behavior with files created by the tester or explicitly selected by the tester. This is a safe validation harness, not a test of sandbox escape, jailbreak, private token APIs, or access to another app's container.

## Device and build record
- Device model:
- iOS version:
- Probe build / commit:
- Date:
- File provider used (On My iPhone / iCloud Drive / other):
- Test file: a harmless tester-owned text or plist file

Do not record full paths, file contents, bookmark bytes, token values, or other private data.

## Test A — selected document start/read/stop
1. In Files, create or copy a harmless test file owned by the tester.
2. In the probe, choose that file.
3. Save the complete diagnostic output.
4. Expected bookkeeping: every successful `startAccessingSecurityScopedResource()` has exactly one matching stop call.
5. A read after stop may succeed or fail depending on provider/cache behavior; do not treat either outcome alone as proof of persistent access.

## Test B — bookmark after app relaunch
1. Select the same tester-owned file and let the probe save its bookmark.
2. Fully close the probe, reopen it, and run “Test saved bookmark after relaunch”.
3. Record bookmark resolution, stale status, start result, read result, and matching stop.
4. Expected: if access starts successfully, exactly one stop is called. A successful read demonstrates access to this user-selected bookmark only.

## Test C — bookmark after device restart
1. After Test B succeeds, restart the device normally.
2. Reopen the probe and run the saved-bookmark test again.
3. Compare with Test B. Record any provider/login/network state that changed.
4. A successful result demonstrates that this selected document bookmark remains usable in this test context; it does not demonstrate access outside the app's authorized document grant.

## Test D — provider comparison
Repeat Tests A and B with one tester-owned file from a different provider/location, where available (for example, local Files storage versus iCloud Drive).
Record provider type and outcomes, not private paths or file contents.

## Result sheet

| Test | startAccessing | Read while active | Bookmark resolve | Read after relaunch/reboot | Matching stop | Notes |
|---|---|---|---|---|---|---|
| A — selected file | | | n/a | n/a | | |
| B — app relaunch | | | | | | |
| C — device restart | | | | | | |
| D — second provider | | | | | | |

## Interpretation rules
- Count only successful starts as requiring a matching stop.
- A false start result means do not attempt a scoped read on that basis and do not issue a matching stop.
- Read-after-stop success is ambiguous; it may reflect an already accessible URL, provider behavior, or caching.
- Bookmark resolution and a successful read apply only to the bookmark the tester explicitly created from their own selected document.
- Do not use another app's private files, attempt to enumerate containers, invoke private iOS APIs, or try to bypass the platform sandbox.

## Relation to the AppState source audit
This matrix validates public document-picker/security-scope behavior and the probe's own bookmark handling. It does not directly execute BlobSwap's private extension-token calls or prove the static AppState observations have a security impact. Those source findings remain separate until independently reproduced in an authorized test build.
