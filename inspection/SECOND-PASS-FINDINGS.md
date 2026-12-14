# Second-pass source findings

Date: 2026-12-13  
Repository: `snowDNS/Jalbreak-test`  
Reviewed snapshot: `blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b`  
Branch: `audit/appstate-token-lifecycle`

## Scope

This is a defensive source review of the archived BlobSwap snapshot and its SwiftUI call sites. No archived application source was changed, no private service was invoked, and no data outside an app-owned or user-selected test environment was accessed. These findings do not establish a jailbreak, sandbox escape, privilege escalation, or cross-app access.

## Findings

### KA-02 — First-launch Keep Alive default is inconsistent between app startup and Settings

**Status:** Source-confirmed default-value mismatch; first-launch runtime behavior not device-tested.  
**Priority:** Low reliability issue.

Evidence:
- `SettingsView` declares `@AppStorage("ka_on") private var ka_on = true`.
- The app initializer separately calls `UserDefaults.standard.bool(forKey: "ka_on")`.
- When the key is absent, `UserDefaults.bool(forKey:)` returns false, while the Settings property wrapper supplies its declared fallback value of true.
- The startup check occurs in the App initializer, before the Settings view needs to be presented. The Settings `.onChange` handler reacts to changes; it is not an explicit initial synchronization step.

**Expected inconsistency:** on a clean install with no saved `ka_on` key, startup can skip `live()` while Settings later displays Keep Alive as enabled. The exact user-visible result should be confirmed on a clean-install device.

**Safe remediation direction:** define one explicit default and read it consistently at startup and in Settings; add a first-launch test that begins with the preference key absent. Do not start background audio merely to satisfy a UI label without an explicit user-facing setting decision.

### PB-03 — Extraction destination is not cleaned when legacy unzip throws

**Status:** Source-confirmed cleanup gap; residual disk impact depends on ZIPFoundation's failure behavior.  
**Priority:** Medium reliability/resource-management issue.

Evidence:
- `pb.unzip(_:)` creates a UUID-named directory under the temporary directory.
- It then calls `FileManager.unzipItem(at:to:)`.
- The function returns the destination URL only after extraction succeeds.
- The cleanup `defer` is installed by the caller (`pb.apply`) only after `unzip(_:) ` returns successfully.

If `unzipItem` throws after the destination has been created, the caller never receives the URL and its cleanup defer is never installed. The app code therefore does not guarantee removal of that failed extraction destination. Whether the library leaves partial files for a particular failure is not established by this source review.

**Safe remediation direction:** establish cleanup ownership inside the extraction helper itself, removing the destination on every thrown error; test malformed archives that fail after destination creation and assert the temporary directory is absent.

### PB-04 — PosterBoard apply is not transactional

**Status:** Source-confirmed partial-update behavior.  
**Priority:** Medium reliability/data-consistency issue.

Evidence:
- `pb.apply(at:)` iterates through imported archives and descriptor folders.
- Each descriptor is copied to the destination immediately by `write_descriptor`.
- If a later archive, descriptor enumeration, or copy operation throws, the function exits without removing descriptors copied earlier in the same apply operation.
- There is no staging/commit phase or rollback list in the reviewed implementation.

**Impact:** a failed apply can leave a partial set of descriptor files behind. This does not establish code execution or access outside the app's authorized environment.

**Safe remediation direction:** validate and stage the complete set first, then commit as one controlled operation; on failure, remove only files created by that operation. Add a test that injects a failure after at least one successful staged item and verifies the destination remains unchanged.

## Revalidated related observations

- The token-validity computed property calls `sandbox_extension_consume` from SwiftUI body construction and discards the returned handle. Runtime frequency and handle semantics remain unmeasured.
- Carrier and PosterBoard URL security-scope ownership remains incompletely tracked, as detailed in `APPSTATE-LIFECYCLE-CALLSITE-REVALIDATION.md`.
- PosterBoard archive processing still lacks explicit download and actual decompressed-output budgets. The 65,536-byte/1-byte metadata mismatch was reproduced in the isolated harness and on the user's iPhone, but it does not prove a crash, device-wide denial of service, remote exploit, or sandbox escape.
- The Keep Alive player/timer startup failure path remains a separate low-priority lifecycle issue documented in `POSTERBOARD-ARCHIVE-INPUT-REVIEW.md`.

## Verification boundary

| Item | Evidence level |
|---|---|
| Keep Alive default mismatch | Source-confirmed; clean-install device check pending |
| Failed extraction cleanup gap | Source-confirmed; library's partial-output behavior not measured for every failure |
| Partial PosterBoard apply | Source-confirmed control flow; failure injection not run against device |
| Archive metadata/output mismatch | Reproduced in isolated harness and on user's iPhone |
| Sandbox escape / privilege escalation / cross-app access | Not demonstrated |

No production or archived app source was modified in this pass.
