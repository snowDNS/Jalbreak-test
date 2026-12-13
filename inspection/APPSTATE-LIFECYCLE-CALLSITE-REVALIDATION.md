# AppState lifecycle audit — call-site revalidation

Date: 2026-12-13

## Scope

Follow-up static review of the archived BlobSwap source at
`inspection/blobswap-source/blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b/`.
This pass rechecked the AppState findings against the SwiftUI call sites and PosterBoard import flow.

No app was built or run. No private iOS API was invoked. No data outside a user-authorized test environment was accessed. This report is not evidence of a jailbreak or sandbox escape.

## Revalidated observations

### APL-R1 — `valid` is evaluated from SwiftUI view construction

The computed property in `helpers/AppState.swift` calls
`sandbox_extension_consume(token)` and discards the returned handle.

Confirmed call sites:
- `views/app/ContentView.swift`: `.disabled(... || !state.valid)` on the Tweaks section.
- `views/app/SettingsView.swift`: `if !state.valid` in the Token section and another `if !state.valid` in the footer.

These are reads from SwiftUI body construction. SwiftUI can reevaluate view bodies; therefore the source permits repeated token-consume calls during ordinary UI updates. The exact runtime frequency and effects have not been measured.

**Conclusion:** confirmed source-level side effect and untracked return value. Whether this leaks handles, changes authorization, or affects stability is unproven.

### APL-R2 — Carrier URL access has no explicit owner lifecycle

In `AppState.init()`, a resolved non-stale bookmark is used to call
`startAccessingSecurityScopedResource()`; its result is ignored.

In `set_carrier(url:)`, a successful start is followed by bookmark creation and persistence. The successful path does not stop access or retain an explicit ownership flag/URL lifecycle. The error path stops access.

In `clear_carrier()`, the bookmark and carrier state are cleared, but no matching stop is issued for the prior URL.

**Conclusion:** the source does not express a balanced start/stop ownership model for the carrier URL. Runtime effects and whether a given provider requires a long-lived scope have not been measured.

### APL-R3 — Poster file collection mixes externally scoped and app-owned URLs

The PosterBoard importer calls `append_poster_file` for URLs selected through the document picker. The online Tendies importer also calls it with a destination created under the app's own Application Support directory.

`append_poster_file`:
- validates the extension;
- calls `startAccessingSecurityScopedResource()` but ignores the Boolean result;
- appends the URL regardless.

Removal and clearing call `stopAccessingSecurityScopedResource()` unconditionally for every stored URL.

**Important qualification:** an app-owned URL may not need a security-scoped grant, so a false start result is not automatically an access failure. The implementation currently does not distinguish app-owned URLs (which need no external scope) from picker-provided URLs (which may require one). It also does not retain whether a successful start occurred before issuing stop.

**Conclusion:** confirmed bookkeeping ambiguity and potentially unmatched stop calls; impact depends on URL provenance and provider behavior. Do not label every false start as a failed import.

## Recommended safe engineering direction

For a non-exploit diagnostic/test harness using only files created by the tester or explicitly selected by the tester:

1. Represent URL provenance explicitly (app-owned vs document-picker URL).
2. Record a successful security-scope start only when one actually occurs.
3. Pair each successful start with exactly one stop when ownership ends.
4. Keep UI rendering free of token-consumption side effects; use an explicit state transition and retain/release handles according to the documented API contract.
5. Log counts and outcomes only; never log token strings, bookmark payloads, private paths, or file contents.

This report intentionally does not implement or describe procedures for obtaining access to other apps' containers.

## Status

- SwiftUI call-site revalidation: complete.
- PosterBoard URL provenance qualification: complete.
- Runtime reproduction: not performed.
- Changes to upstream BlobSwap implementation: none.
- Jailbreak / sandbox escape / cross-app data access: not established.
