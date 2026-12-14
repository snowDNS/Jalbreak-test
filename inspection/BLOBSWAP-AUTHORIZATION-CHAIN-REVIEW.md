# BlobSwap authorization-chain review — static findings

Date: 2026-12-13

## Scope and limits

Static review of the archived source snapshot only:
`inspection/blobswap-source/blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b/blobswap/`.

No device execution, XPC invocation, bookmark forging, token consumption, target probing, or access to another app's data was performed. This document deliberately records the trust boundaries and evidence gaps, not a reproduction procedure.

## High-level architecture observed

The implementation has two distinct phases:

1. A carrier bookmark is selected by the user and retained by the app. The source parses metadata from that bookmark and derives a provider identifier.
2. A private-framework/XPC path attempts to resolve a modified bookmark through an Apple service. If the returned wrapper contains scope data, the app consumes that scope and later requests a sandbox extension for its configured target.

The source therefore depends on more than the SwiftUI token property:
- a private framework and private XPC service;
- a runtime-discovered, undocumented protocol;
- a bookmark wrapper implementation and its returned scope field;
- private sandbox extension functions;
- the OS accepting the resolved scope and granting the expected access.

The source snapshot alone cannot establish that these dependencies work on a particular iOS build.

## Findings

### CHAIN-01 — The grant path is conditional and has multiple failure exits

The grant helper can return early when the private framework/protocol is unavailable, the connection cannot be created, the carrier is absent or malformed, bookmark replacement fails, the XPC call times out, the service returns no wrapper, or the wrapper has no scope.

The caller in `AppState.issue_token()` does not receive a success/failure result from this helper. It proceeds to request a file sandbox token afterward. Consequently, a successful call to the later token-issuance function must not be treated as proof that the preceding carrier/XPC grant succeeded.

**Evidence status:** directly visible in source. Runtime success rate and OS-version compatibility are unknown.

### CHAIN-02 — The app conflates several authorization states

The UI's `valid` property tests whether a saved token can be consumed; it does not independently verify the intended resource operation. The grant helper, the token issuance call, token consumption, and a real file operation are separate events.

A rigorous assessment must report these separately:
- carrier bookmark resolved and accepted;
- private service returned a wrapper;
- scope data was present;
- consume operation returned a nonnegative handle;
- a harmless, app-owned control file operation succeeded;
- the same operation failed when the app-owned test authorization was absent.

A successful earlier stage does not imply a successful later stage.

**Evidence status:** follows from the separation of calls and checks in source. No runtime measurements have been collected.

### CHAIN-03 — Target readability is a weak and incomplete oracle

The helper records a pre/post `access(..., R_OK)` result for the configured target. A readable result alone does not identify which authorization mechanism made it readable, whether the result reflects a pre-existing permission, or whether the access applies to descendants and files.

A controlled test would need a temporary resource owned by the test app, baseline measurements, explicit authorization-state logging, and a negative control. It must not probe other apps' private containers.

**Evidence status:** methodological limitation of the current logging, not proof of a defect.

### CHAIN-04 — The consumed handle lifecycle is not represented in AppState

The Swift layer's computed `valid` property consumes the persisted token and discards the returned handle. The Objective-C grant helper also consumes returned scope data without exposing a handle owner or release operation to the Swift layer. The archived bridge header declares consume and issue functions, but does not declare a matching release function.

This is sufficient to identify missing ownership/lifecycle documentation in this snapshot. It is not sufficient to assert a leak or specify the correct private-API release contract for a target iOS version.

**Evidence status:** source-level observation; runtime resource impact unmeasured.

## Security conclusion

This is a private-API authorization experiment, not a demonstrated jailbreak.

The reviewed code does not establish:
- kernel or root privilege;
- persistence across reboot;
- arbitrary code execution;
- a general sandbox escape;
- access to another app's private data;
- reliable behavior across iOS versions.

The strongest defensible conclusion is that the source attempts to obtain a sandbox extension through a private bookmark-resolution path. Whether that path succeeds, and what exact authority the returned scope conveys on a specific OS build, remains unverified.

## Safe next validation

Use a separate test build and a temporary directory/file created by that same test app. Record only Boolean outcomes and counters. Compare baseline access, access during the app's own documented file-picker grant, and access after releasing that grant. Include negative controls and repeat after app relaunch. Do not direct the test at system or third-party app containers.

## Status

- Static source-chain review: complete.
- Private API/XPC runtime behavior: unverified.
- Device test: not performed.
- Jailbreak / root / cross-app access: not established.
