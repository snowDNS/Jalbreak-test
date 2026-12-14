# Filza-27 MCM lease semantics: activation vs direct accessibility

Date: 2026-12-13

## Scope and source

Reviewed public source in `R0GUEEE/Filza-27`, branch `main`, tree commit:
`3e1790ac3fb795c9a285f9fb2cb51fd6fd2627ec`.

Files inspected:
- `MCMBridge.h`
- `MCMBridge.m`
- `MCMFilzaIntegration.h`
- `MCMFilzaIntegration.m`
- `ThirdParty/3105/Sources/ContainerIdentityResolver.swift`
- `BadQuerySystemProbe.m`

This is a static source review. No IPA was installed, no iOS private API was invoked, and no access to another app's data was attempted.

## Finding F27-MCM-01: "activate succeeded" and "sandbox token activated" are distinct states

The `MCMLease` class exposes separate state properties:
- `tokenPresent`
- `activated`

In `MCMLease -activate:`, the implementation copies a token, sets `tokenPresent`, and calls the ContainerManager activation function. If that does not activate, iOS 26+ has a fallback: if the container root is already directly openable by the current process, the method returns `YES` while deliberately leaving `self.activated == NO`.

The method's return value therefore means "the path is usable by this process", not necessarily "a sandbox extension token was activated". The source comment explicitly documents this distinction.

### Why it matters

Callers must not use the Boolean return alone as proof that a sandbox extension was granted. Correct diagnostics should report at least:
1. lookup returned a container path;
2. token was present;
3. token activation succeeded;
4. path was independently accessible without activation.

This avoids misreporting a directly accessible path as a newly granted capability.

### Existing lifecycle handling

The inspected `MCMLease` retains its query and copied activation object and frees them in `invalidate`; `dealloc` also calls `invalidate`. The inspected `ContainerIdentityResolver.resolve` uses `defer` to release a successful access handle on both metadata success and failure. These are positive lifecycle patterns in the inspected code, not proof that every caller is balanced.

## Finding F27-MCM-02: discovery is deliberately multi-stage and bounded

The MCM bridge first performs metadata-only identifier enumeration. On iOS 26+, when class-2 enumeration is sparse, it has a LaunchServices-store fallback. Candidate identifiers are syntactically validated and then individually checked for a class-2 container before being returned.

The source sets explicit limits for store scanning, candidate count, file size, and per-candidate verification. This is a useful defensive design pattern: discovery candidates are not treated as confirmed containers until a separate lookup validates them.

This report does not reproduce or document any procedure for bypassing sandbox policy.

## Finding F27-MCM-03: read visibility is explicitly separated from write authority

`BadQuerySystemProbe.m` records directory enumeration, POSIX write permission, filesystem mount flags, and an effective-write classification separately. It explicitly treats a read-only mount as non-writable even when directory enumeration succeeds.

This reinforces an important interpretation rule: visible files or a successful directory listing do not prove write access, root access, or a jailbreak.

## Comparison with BlobSwap

The archived BlobSwap AppState audit identified a computed property that consumes a token during view evaluation and does not retain the returned handle. The Filza-27 MCM code inspected here uses an explicit lease object with separate token/activation state and an explicit invalidation path. These are different resource models and should not be conflated.

The public source reviewed here does not establish that the Silzee IPA shown in the user's screenshot was built from this exact repository or commit.

## Safe follow-up

For any future runtime test, report the four MCM states above separately and use only a test app/container and files created for that test. Do not infer cross-app access from a UI listing or from a successful path lookup.
