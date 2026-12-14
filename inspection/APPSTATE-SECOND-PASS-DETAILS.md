# AppState audit — second-pass source verification

Date: 2026-12-13
Repository: snowDNS/Jalbreak-test
Reviewed source snapshot: archived BlobSwap commit `99d8e2e2f38c52ab5a96fd56082b70538ab7870b`

## What was rechecked

This pass reopened the archived `AppState.swift`, `ContentView.swift`, `SettingsView.swift`, `PosterView.swift`, and `TendiesView.swift`. It is static source verification only; no runtime behavior was measured and no upstream code was changed.

## Confirmed call-site details

### APL-01 — computed token validity check

`AppState.valid` directly invokes `sandbox_extension_consume(token)` and discards the returned value. The property is read from:
- `ContentView.body`, in the Tweaks section's `.disabled(... || !state.valid)`;
- `SettingsView.body`, in the Token section's conditional button;
- `SettingsView.body`, again in the Token section footer condition.

These are SwiftUI body-evaluation paths. The source therefore confirms a side effect in a computed property used by rendering. SwiftUI can reevaluate these bodies, but the exact number of calls, resource impact, and authorization effect are not established by static review.

**Classification:** source-level lifecycle/design defect; runtime impact unknown.

### APL-02 — carrier scope ownership

The exact implementation has three relevant paths:
- Initialization resolves a stored bookmark and, when non-stale, calls `startAccessingSecurityScopedResource()`; the result is ignored and no ownership state is retained.
- `set_carrier(url:)` returns immediately if start fails. If start succeeds and bookmark creation succeeds, it persists the bookmark and carrier path but does not stop the scope or retain an explicit URL/Boolean ownership record. Its catch path does stop.
- `clear_carrier()` removes persisted bookmark and carrier state but does not stop access to the prior URL.

One additional user-visible consequence: `ContentView` calls `issue_token()` immediately after `set_carrier(url:)` in the file-importer success handler. If the scope start failed, `set_carrier` returns with no carrier path, and `issue_token` follows its existing no-carrier failure path. This is a handled failure path, not proof of unauthorized access.

**Classification:** confirmed incomplete ownership bookkeeping; exact provider/runtime consequences unknown.

### APL-03 — poster URL provenance is mixed

The call sites confirm two different URL origins flow into the same `append_poster_file` method:
- `PosterView` passes URLs returned by the user-facing document picker.
- `TendiesView` passes a downloaded destination URL returned by `download_tendies`, which is app-managed imported content.

The shared method calls `startAccessingSecurityScopedResource()` and discards the Boolean result before appending every accepted URL. Removal and clearing unconditionally call stop for every stored URL.

This means the collection does not distinguish picker-provided URLs that may need a security scope from app-owned URLs that generally do not need an external security-scoped grant. A false start result for an app-owned URL is not itself an import failure. The confirmed defect is the absence of provenance and successful-start bookkeeping, which can lead to unmatched stop calls and ambiguous handling.

**Classification:** confirmed bookkeeping/provenance ambiguity; runtime impact depends on URL type/provider.

## Safe next engineering step

Do not patch the archived upstream snapshot. If a separate, non-exploit test harness is developed, model each imported resource with:
- URL;
- provenance (app-owned vs user-selected/document-provider);
- whether this component successfully started a security scope;
- a single explicit release path for scopes it owns.

Keep UI rendering side-effect-free. Any token lifecycle experiment should use only documented, authorized test resources and record counts/outcomes, never token values or private paths. Confirm the applicable API contract before designing handle release semantics.

## Boundaries and status

- Static source revalidation: complete for the listed call sites.
- Runtime reproduction: not performed.
- Upstream source modified: no.
- Cross-app access, sandbox escape, privilege escalation, or jailbreak: not demonstrated.
