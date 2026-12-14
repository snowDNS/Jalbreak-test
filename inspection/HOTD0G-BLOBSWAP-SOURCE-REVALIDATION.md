# hotd0g / BlobSwap source revalidation

Date: 2026-12-13

## Why this correction exists

A previous informal comparison referred to an `MCMBridge.m` file and attributed behavior to it. That attribution is not supported by the public `lostfnm/hotd0g` repository tree inspected for this report. The relevant public PoC source is `poc/hotd0g/Hotd0gShim.m`. Do not cite `MCMBridge.m` as evidence for hotd0g unless a separate, verifiable repository or exact source revision is supplied.

## Exact source revisions inspected

- hotd0g: `lostfnm/hotd0g`, branch `main`, tree commit `74196365492f8c1132587869b60984aa7f8ab978`.
- BlobSwap: `rooootdev/blobswap`, commit `99d8e2e2f38c52ab5a96fd56082b70538ab7870b`.
- This is a source review only. No IPA was installed, no private service was invoked, and no device runtime behavior was measured.

## Confirmed source observations

### RV-01 — hotd0g has a structured before/after diagnostic path

In `Hotd0gShim.m`, the diagnostic path records status before and after a resolution attempt, including readability, writability and listing-related fields. It distinguishes a path that was already accessible from one that appears newly accessible after the operation.

This is better evidence discipline than a single post-operation read check. It still does not, by itself, prove causation or establish behavior on a different device/build.

### RV-02 — hotd0g's release behavior is conditional and path-specific

The source declares both sandbox-extension consume and release functions. In the diagnostic routine around lines 1217–1230, successful handles are released only when the `releaseScopes` option is enabled. That routine accounts for three scope values and records release errors.

Other code paths consume a scope and log the returned handle without an adjacent release in that function. Therefore it is inaccurate to say that every hotd0g token consumption is automatically released. The correct statement is narrower: the PoC contains an explicit, optional release path in a particular diagnostic routine.

### RV-03 — BlobSwap's inspected consume call does not retain a release path

In `blob_swap.m` around lines 229–241, the returned handle is stored in a local variable and printed. No release call appears in that inspected function.

In `AppState.swift`, the computed property `valid` calls the consume function and returns only a Boolean comparison. The returned handle is not retained by the property. UI reevaluation can therefore repeat a side-effecting operation; runtime frequency and impact have not been measured.

### RV-04 — security-scoped URL bookkeeping is separate from extension-handle bookkeeping

BlobSwap's `AppState.swift` also starts security-scoped access for carrier and poster URLs. Some success/clear/removal paths do not visibly balance those calls in the inspected source. These are separate APIs and resource lifecycles; do not conflate their counters with sandbox-extension consume/release handles.

## What this report does not establish

- It does not establish that either project works on a particular iOS build.
- It does not establish root access, arbitrary code execution, or a jailbreak.
- It does not establish access to any other app's data on a live device.
- It does not establish a crash, permanent permission, or a practical exploit impact.
- It does not validate any third-party IPA as matching either repository.

## Safe next experiment

Use a separate test build and a temporary directory owned by that test app. Record only:
- baseline access status before the test;
- access status after the test;
- counts of successful consume and matching release operations;
- counts of successful security-scope starts and matching stops;
- operation outcome and OS build identifier.

Never log token contents, token previews, bookmark payloads, private paths, or file contents. Test only files created by the test app. Keep runtime results separate from source-level conclusions.

## Source locations

- hotd0g: `poc/hotd0g/Hotd0gShim.m` (consume/release declarations, diagnostic status path, optional release block).
- BlobSwap: `blobswap/exploit/blob_swap.m` (scope consume and local handle).
- BlobSwap: `blobswap/helpers/AppState.swift` (computed `valid` property and security-scoped URL lifecycle).
