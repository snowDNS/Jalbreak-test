# hotd0g vs BlobSwap: implementation comparison

Date: 2026-12-13

## Scope

Static comparison of the public repositories:
- `lostfnm/hotd0g`, main at `74196365492f8c1132587869b60984aa7f8ab978`
- `rooootdev/blobswap`, main at `99d8e2e2f38c52ab5a96fd56082b70538ab7870b`

Reviewed source includes hotd0g README and `Hotd0gShim.m`, plus BlobSwap `blob_swap.m`, `bookmark.m`, and `AppState.swift`.

No IPA was installed, no private iOS service was invoked, and no attempt was made to access data belonging to another app. This report intentionally omits operational bookmark-forgery details and target-path recipes.

## Finding HD-BS-01: Different bookmark input models

The hotd0g PoC diagnostic path creates a bookmark from a URL already supplied to its diagnostic function, resolves it through the VoiceShortcuts interface, and records before/after filesystem status.

BlobSwap instead keeps a user-selected carrier bookmark and modifies its bookmark record before sending it to the same general VoiceShortcuts bookmark-resolution interface.

This is a material architectural difference: hotd0g's inspected diagnostic flow is organized around measuring a path's before/after accessibility, while BlobSwap's flow uses a retained carrier bookmark as an input to its transformation stage.

This comparison describes source structure only; it is not a recipe for reproducing the underlying vulnerability.

## Finding HD-BS-02: Diagnostics and evidence quality

The inspected hotd0g diagnostic code reports:
- whether a path existed before the operation;
- readability, writability, and directory-listing status before and after;
- whether access appears newly available or was already available;
- token class and handle result;
- device and OS identity fields.

It also treats an initial inability to stat a path as untested rather than proof of denial. This is a useful measurement discipline: "not tested" is not the same as "access denied", and a successful lookup is not automatically a newly acquired capability.

BlobSwap's inspected flow logs the target's readability before and after, but does not provide the same structured evidence record. A positive read check after the operation alone does not establish that the operation caused the access.

## Finding HD-BS-03: Handle lifecycle differs

The hotd0g source declares both sandbox extension consume and release functions. A separate diagnostic path includes an option to release successfully consumed handles and counts release errors. Not every hotd0g code path should therefore be assumed to release handles automatically; the behavior depends on which diagnostic path and option is used.

BlobSwap's inspected consume call stores the returned handle only in a local variable for logging. The inspected source does not release it afterward. The AppState computed property also consumes the saved token as a side effect of evaluating `valid`, without retaining the returned handle.

This corroborates the previously documented BlobSwap lifecycle concern. It does not by itself prove a device crash, permanent permission, or access beyond the intended process.

## Finding HD-BS-04: Different project goals and scope

The hotd0g README presents a research write-up and PoC, with explicit discussion of the affected service boundary and claimed filesystem scope. BlobSwap packages a more focused carrier/token workflow with SwiftUI application state and UI.

The README claims are author statements, not independently reproduced findings in this audit. Compatibility claims must be tied to exact device build and exact binary.

## What this establishes

- Both projects discuss the VoiceShortcuts bookmark-resolution surface.
- Their inspected bookmark-input workflows are not identical.
- hotd0g contains richer before/after diagnostics and an explicit release mechanism in a diagnostic path.
- BlobSwap has at least two token-consumption lifecycle concerns already documented in the AppState audit.

## What remains unproven

- Whether a particular Filza-27 IPA contains either repository's exact code.
- Whether either implementation works on the user's exact iOS build.
- Whether a given successful path lookup represents a newly granted capability.
- Any runtime impact beyond the source-level behavior described here.

## Safe next step

Improve BlobSwap's observability in a separate test build using only app-owned temporary files: distinguish pre-existing access from newly available access, record consume/release counts without logging token contents, and ensure each successful handle is released in the test harness. Do not test unrelated app containers or attempt to expand access.
