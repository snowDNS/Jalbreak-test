# AppState audit — verification status and remediation plan

Date: 2026-12-13  
Repository: `snowDNS/Jalbreak-test`  
Branch: `audit/appstate-token-lifecycle`  
Pull request: #2 (draft; open; not merged)

## Current CI status

The latest checked commit, `8594e74135483742d3a2abf4238010a2f5e5c568`, has successful GitHub Actions runs for both push and pull-request events:

| Check | Push run | PR run | Result |
|---|---:|---:|---|
| AppState source audit | #23 — `49086043549` | #24 — `49086046438` | success |
| AppState Lifecycle Harness | #2 — `49086043550` | #3 — `49086046431` | success |

The lifecycle harness contains six unit tests. It validates only an isolated bookkeeping model using a mock implementation; it does not execute iOS security-scope APIs or the archived BlobSwap app.

## Findings and recommended engineering changes

### APL-01 — token consumption in a computed UI property

**Evidence:** the archived `valid` computed property calls `sandbox_extension_consume(token)` and discards the returned handle. SwiftUI views read this property while constructing their bodies.

**Recommendation:** make token validation an explicit state transition outside view rendering. Keep rendering side-effect-free. Define ownership and release behavior only after confirming the documented contract for the supported OS versions. Do not treat a Boolean result as a substitute for tracking a resource handle.

**Verification still needed:** an authorized runtime test that records consume/release counts using a harmless app-owned control resource. No token values should be logged.

### APL-02 — carrier security-scope ownership is incomplete

**Evidence:** initialization ignores the result of starting access; the successful carrier-setting path does not retain an explicit ownership record; clearing the carrier does not visibly stop the prior URL.

**Recommendation:** model the active carrier as a resource with explicit ownership state. On replacement or clear, release only a scope this component successfully started, exactly once. On restore, record whether start succeeded before treating the carrier as active.

**Verification still needed:** exercise select, replace, restore, and clear using folders created by the test app or explicitly selected by the tester. Check balanced successful-start/stop counts.

### APL-03 — poster collection mixes URL origins

**Evidence:** document-picker URLs and app-managed downloaded URLs enter the same collection. The current code ignores the start result and later stops every stored URL.

**Recommendation:** preserve URL provenance (app-owned vs document-picker) and whether a scope start actually succeeded. App-owned URLs should not be treated as externally scoped resources. Stop only scopes successfully started by this owner.

**Verification still needed:** test app-owned and picker-selected temporary files separately, including a simulated failed start, and assert there is no unmatched stop.

## What is verified vs. not verified

- Static source checks: **passed** in CI.
- Six isolated bookkeeping unit tests: **passed** in CI.
- Real iOS runtime reproduction of the archived BlobSwap behavior: **not performed**.
- Upstream BlobSwap code modified: **no**.
- Sandbox escape, cross-app data access, privilege escalation, or jailbreak demonstrated: **no**.

The green checks establish that the audit assertions and the separate mock bookkeeping model pass. They do not establish that the original app is exploitable or that the proposed model has been integrated into it.

## Suggested next sequence

1. Keep PR #2 draft until the findings and scope are reviewed.
2. If a separate benign diagnostic app is used, add only lifecycle counters and tests for app-owned/user-selected files.
3. Review any proposed fix against the exact iOS API contract and supported OS versions.
4. Re-run the source checks and unit tests after each isolated change.
5. Do not patch the archived upstream snapshot or test against another app's private data.

## CI links

- [AppState source audit — push run #23](https://github.com/snowDNS/Jalbreak-test/actions/runs/49086043549)
- [AppState source audit — PR run #24](https://github.com/snowDNS/Jalbreak-test/actions/runs/49086046438)
- [Lifecycle harness — push run #2](https://github.com/snowDNS/Jalbreak-test/actions/runs/49086043550)
- [Lifecycle harness — PR run #3](https://github.com/snowDNS/Jalbreak-test/actions/runs/49086046431)
- [Draft pull request #2](https://github.com/snowDNS/Jalbreak-test/pull/2)
