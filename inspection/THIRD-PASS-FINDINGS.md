# Third-pass reliability and lifecycle findings

Date: 2026-12-13
Repository: `snowDNS/Jalbreak-test`
Reviewed snapshot: `blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b`
Branch: `audit/appstate-token-lifecycle`

## Scope and safety boundary

This pass reviewed token-state error propagation, XPC lifecycle handling, and entitlement-check resource ownership. It did not invoke the private VoiceShortcuts service, attempt sandbox bypass, alter the archived application source, or access data outside an app-owned/user-selected test environment. Findings are defensive observations, not proof of a working jailbreak or sandbox escape.

## Findings

### CF-01 — SecTask object is not released

**Status:** Source-confirmed Core Foundation ownership defect.
**Priority:** Low; small resource leak per entitlement check.

Evidence in `exploit/utils.h`, `get_entitlement_val`:
- `SecTaskCreateFromSelf(NULL)` returns an owned `SecTaskRef`.
- If `SecTaskCopyValueForEntitlement` returns null, the function returns without releasing `task`.
- On the normal path, `value` is released, but `task` is not.
- The function is called during app startup to check the Siri entitlement.

**Impact:** the owned task object is leaked on every invocation. This is a bounded, low-severity lifecycle issue in the current call path, not an entitlement bypass.

**Safe remediation direction:** use a single cleanup path (or scoped ownership wrapper) that releases the task on both success and failure; retain the existing release of the copied entitlement value. Add a small ownership-focused test/review check where feasible.

### XPC-01 — Connection invalidation does not clear cached connection/proxy state

**Status:** Source-confirmed lifecycle gap; stale-proxy behavior not device-tested.
**Priority:** Medium reliability risk.

Evidence in `exploit/blob_swap.m`:
- `g_conn` and `g_proxy` are process-global cached objects.
- `invalidationHandler` and `interruptionHandler` only log messages.
- The invalidation handler does not clear the cached proxy/connection state.
- `bs_connect()` returns success immediately whenever `g_proxy` is non-null, without checking whether the associated connection remains usable.
- The proxy error handler logs the error but does not update connection state.

**Impact:** after a connection interruption or invalidation, subsequent callers may reuse a proxy whose connection state is no longer usable. The source establishes the missing state reset; whether a particular interruption recovers transparently or causes subsequent calls to fail requires controlled runtime testing.

**Safe remediation direction:** model connection state explicitly, invalidate cached state when the connection is invalidated, and make callers handle connection errors as recoverable failures. Test with a mock connection lifecycle; do not rely on private-service access as a test prerequisite.

### TOKEN-01 — Token issuance ignores the result of the preceding grant attempt

**Status:** Source-confirmed error-propagation gap; intended dependency semantics not established.
**Priority:** Medium diagnostic/reliability concern.

Evidence:
- `AppState.issue_token()` invokes `bs_grant(path)` and then proceeds to call `sandbox_extension_issue_file` regardless of whether the grant operation succeeded.
- The C declaration and implementation of `bs_grant` return `void`.
- `bs_grant` has multiple early-return paths (connection setup, target validation, carrier parsing, bookmark replacement, timeout, wrapper resolution, and scope handling) that are not reported to the Swift caller as a structured result.

**Impact:** the UI cannot distinguish “grant stage failed” from “grant stage completed” before proceeding. A later token-generation result may therefore be presented without clear diagnostic context about the preceding operation. This review does not assert that a grant failure must always prevent token issuance; that dependency must be established from the intended design and documented API behavior.

**Safe remediation direction:** define explicit, non-sensitive status/error reporting for each stage and ensure the UI presents the actual failure stage. Do not treat a non-null generated token string alone as proof that the requested access is authorized or functional.

## Verification boundary

| Observation | Evidence |
|---|---|
| SecTask ownership leak | Source-confirmed |
| XPC cached state not reset on invalidation | Source-confirmed |
| Cached proxy fails after interruption/invalidation | Not runtime-tested |
| Grant result is not propagated to Swift | Source-confirmed |
| Token issuance must be blocked on every grant failure | Not established |
| Jailbreak, sandbox escape, privilege escalation, cross-app access | Not demonstrated |

## Next safe validation

- Add a mock-only XPC state-machine test for connected, interrupted, invalidated, and reconnecting states.
- Add a focused ownership review/test for the entitlement helper.
- Add UI tests that verify distinct stage-specific failure messages.
- Keep private XPC service calls and sandbox-boundary testing out of automated CI.
