# AppState security-scope and token lifecycle audit

## Scope

This is a source-level review of the archived BlobSwap source at
`inspection/blobswap-source/blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b/`.
It does not modify the app, invoke private services, or access data outside the app's own
authorized test environment.

The observations below are code-level findings. They are not proof of a sandbox escape,
arbitrary code execution, access to another app's container, or jailbreak.

## Findings

### APL-01 — Token validation consumes an extension as a computed-property side effect

**Location:** `blobswap/helpers/AppState.swift`, `AppState.valid`

```swift
var valid: Bool {
    (sandbox_extension_consume(token) ?? -1) >= 0
}
```

Every evaluation calls `sandbox_extension_consume`. The returned handle is immediately
discarded, and the class does not track a consumed handle or its release lifecycle.

The property is read from SwiftUI view construction/conditions, including
`ContentView.swift`'s `.disabled(... || !state.valid)` and multiple conditions in
`SettingsView.swift`. SwiftUI may reevaluate view bodies; therefore this is not a
side-effect-free validity check and can consume repeatedly.

**Impact (needs runtime confirmation):** repeated consumption may create untracked
extension handles/resources. The source does not establish that the token is invalidated,
that access is broadened, or that another app's data becomes readable.

**Recommended remediation:** make validation an explicit operation, not a computed
property. Track the result/handle in a well-defined owner, consume only at a deliberate
lifecycle point, and release a successfully consumed handle when it is no longer needed
or when the token is replaced/cleared. Confirm the exact consume/release contract for
the target iOS versions before implementing the change. UI rendering should read cached
state only.

### APL-02 — Carrier security-scoped access is not balanced on success or clear

**Location:** `blobswap/helpers/AppState.swift`, `init()`, `set_carrier(url:)`,
and `clear_carrier()`

- During initialization, a resolved bookmark calls
  `startAccessingSecurityScopedResource()`, but the Boolean result is ignored and no
  matching stop is recorded.
- `set_carrier(url:)` starts access and, on success, stores the bookmark/path without
  stopping access or retaining the URL as the owner of that access. The catch path does
  call stop.
- `clear_carrier()` clears persisted state and the native carrier but does not stop
  access to the previously selected URL.

**Impact:** the app can retain security-scoped access longer than intended, and it has no
clear ownership model for releasing the previous carrier when replaced or cleared.
This is a resource-lifecycle issue, not evidence of access beyond the selected folder.

**Recommended remediation:** keep the currently authorized carrier URL in AppState.
When replacing or clearing it, stop access to the old URL if this instance successfully
started it. On initialization, only accept the carrier as active if access starts
successfully. Balance every successful start with exactly one stop, including teardown.

### APL-03 — Poster-file list records URLs even when security-scope start fails

**Location:** `blobswap/helpers/AppState.swift`, `append_poster_file(_:)`

The method ignores the Boolean result of `startAccessingSecurityScopedResource()` and
appends the URL regardless. Removal later unconditionally calls
`stopAccessingSecurityScopedResource()`.

**Impact:** the app can treat an inaccessible URL as an imported file and issue a stop
without a corresponding successful start. This can cause file access failures and
unbalanced resource bookkeeping.

**Recommended remediation:** record whether access was successfully started alongside
each URL; only stop when that recorded state is true. Handle URLs that do not require
security-scoped access separately if the app supports them.

## Safe verification plan

These checks require a macOS/iOS development environment and should use only a
temporary folder and files created by the tester inside the app's own test account.

1. Add temporary diagnostic counters around successful start/stop calls and extension
   consume/release calls; do not log token strings or file contents.
2. Open and close the relevant SwiftUI screens repeatedly. Confirm that merely rendering
   a view does not consume another extension.
3. Select a temporary carrier folder, replace it with a second temporary folder, then
   clear it. Confirm each successful start has exactly one matching stop.
4. Import and remove a temporary poster archive. Confirm failed starts are not recorded
   as active scopes and no unmatched stop is issued.
5. Run the tests on each supported iOS version. Do not test by probing other apps'
   containers or attempting to bypass the OS sandbox.


## Isolated lifecycle harness — test evidence

A separate Swift Package was added at `tests/AppStateLifecycleHarness/`. It tests a
small resource-ownership bookkeeping model through an injected mock; it does not call
the archived app's APIs or change the archived BlobSwap source.

The six passing XCTest cases cover:

1. App-owned resources do not start or stop an external security scope.
2. A successful document-picker start is paired with exactly one stop, including
   repeated removal.
3. A failed document-picker start is not retained and is never stopped.
4. Clearing multiple resources stops only resources whose starts succeeded, and a
   repeated clear is harmless.
5. Duplicate registration does not start the same resource twice.
6. Removing an unknown resource is a no-op.

**CI evidence (2026-12-13):**
- Pull-request run `49087901722` — AppState Lifecycle Harness: completed, success.
- Pull-request run `49087901740` — AppState source audit: completed, success.
- Push run `49087898427` — AppState source audit: completed, success.
- The harness run executes `swift test` on macOS; the test source contains six
  XCTest methods.

**What this establishes:** the isolated bookkeeping model satisfies the listed mock-based
unit tests, and the current PR checks are green.

**What this does not establish:** that the archived BlobSwap implementation has been
fixed, that its runtime behavior was reproduced, that `sandbox_extension_consume`
has a particular release contract, or that any sandbox escape, cross-app access,
privilege escalation, or jailbreak is possible. The harness is a safe design test,
not a runtime exploit test.

## Engineering recommendations after harness validation

- **APL-01:** remove side effects from the computed `valid` property. Treat token
  consumption as an explicit, owned lifecycle operation and verify the documented
  platform contract before selecting any release behavior. Do not infer a release
  function or handle semantics from this mock harness.
- **APL-02:** represent the currently selected carrier together with explicit ownership
  of any successful scope start; release only scopes this component actually started
  when replacing or clearing the carrier.
- **APL-03:** preserve resource provenance (app-owned vs document-picker) and successful
  start state. Stop only successfully started scopes; app-owned downloads should not be
  treated as picker grants.
- Keep the harness independent from the archived source until a separately reviewed,
  non-exploit implementation is available. Add adapter-level tests only for documented
  public APIs and user-selected test files.

## Updated status

- Static source revalidation: complete for the listed call sites.
- Isolated bookkeeping harness: six XCTest cases pass in GitHub Actions.
- Current PR checks: source-audit and harness workflows completed successfully.
- Runtime reproduction of the archived app: not performed.
- Archived/upstream app source modified: no.
- Security impact beyond resource-lifecycle correctness: unproven.
