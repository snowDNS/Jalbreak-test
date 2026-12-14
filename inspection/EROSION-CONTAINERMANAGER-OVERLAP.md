# Erosion / ContainerManager class-7 overlap review

Date: 2026-12-14

## Executive summary

A source-level comparison found that Erosion 1.0 contains the same central ContainerManager access pattern described by the public `evenworse_query` proof of concept: an app-group-scoped class-7 query, a part-3 query, a symlink in the app group's cache location, retrieval of a container result, copying a sandbox extension token, and consuming that token.

A full call-site pass shows that this wrapper is used by container identification, the file browser, and several tweak workflows. The source also exposes multiple places where a returned extension handle is not visibly released. These are concrete audit findings, but they do not prove that the newer PoC's full claimed impact works on the user's exact OS build.

## Erosion source reviewed

Repository: https://github.com/jailbreakdotparty/Erosion

Files:
- `Erosion/Exploits/worse_query.m`
- `Erosion/Exploits/WorseQuerySwift.swift`
- `Erosion/worse_query.h` (native interface; exact repository path may differ by project layout)
- `Erosion/Erosion.entitlements`
- `Erosion/Handlers/Global/FSHandlers.swift`
- `Erosion/FileManager/Helpers/InfoHelpers.swift`
- `Erosion/FileManager/Browser/FileBrowserView.swift`
- `Erosion/Tweaks/ConfigView.swift`
- `Erosion/Tweaks/GestaltView.swift`
- `Erosion/Tweaks/PosterBoardView.swift`
- `Erosion/Tweaks/KeypadView.swift`
- `Erosion/Tweaks/OperationsView.swift`

The native implementation visibly configures ContainerManager query class 7 and part 3, uses Erosion's App Group, temporarily replaces its `Library/Caches` entry with a symlink to a supplied target, obtains a query result, copies a sandbox token, consumes it, and returns the resulting handle. The Swift wrapper exposes this through `grantAccess(path:)`. It selects an alternate query flag value for a specific iOS 26 AppGroup-path condition.

## Call-site map and impact boundaries

| Call site | What the source does after requesting access | What this establishes |
|---|---|---|
| `FSHandlers.getContainerPath` → `getBIDFromXattr` | Requests access for each candidate path, then reads `com.apple.containermanager.identifier` with `getxattr`. | Container-identification metadata is queried. This is not a private-payload file read. |
| `FileBrowserView.onAppear` | When `shouldGrant` is true, requests access and then calls the directory-loading path on reported success. | The wrapper is connected to user-facing browsing; the later listing path differs for ordinary folders and container views. |
| `ConfigView.doSetup` | If the SharedDeviceConfiguration file is not writable, requests access to the configuration-profiles directory; later code reads/writes configuration plist files. | A tweak workflow attempts access to a configuration location. Source alone does not prove the write succeeds on a stock device. |
| `GestaltView` | If the MobileGestalt target is not writable, requests access to the target's parent directory; later code applies MobileGestalt changes. | A write-oriented workflow is connected to the wrapper. Actual write success is not independently established here. |
| `PosterBoardView` | Builds target paths from selected descriptor targets and requests access for each target before proceeding with the PosterBoard operation. | The wrapper is used for selected PosterBoard-related paths; this does not prove arbitrary SystemGroup access. |
| `KeypadView.onAppear` | If the MobilePhone container path is not readable, requests access, then loads current keypad data. | A read-oriented workflow targets the Phone app container path; actual protected-content access is not proven by this call alone. |
| `OperationsView` | User enters a path and explicitly presses “Grant Access”; on reported success, the UI enables export/overwrite/move/delete operations. | A user-directed file-operation interface is exposed after the wrapper reports success. This is the highest-risk general-purpose call site and deserves careful maintainer review. |

### Extension-handle lifetime review

The native API returns a handle from `sandbox_extension_consume`; Erosion provides `worse_query_release(handle)` through `releaseHandle`. In the reviewed call sites:

- `getBIDFromXattr` releases the handle only after a successful `getxattr`. If `getxattr` fails, it returns early without releasing the positive handle.
- `ConfigView.doSetup` checks the success flag but does not visibly release the returned handle after its configuration-file work.
- `GestaltView` checks the success flag but does not visibly release the returned handle in the inspected flow.
- `PosterBoardView` checks the success flag but no matching release is visible in the inspected call path.
- `KeypadView` discards the returned tuple and does not visibly release a positive handle.
- `OperationsView` retains only a Boolean UI state and does not visibly retain/release the returned handle when the user changes path or leaves the view.
- `FileBrowserView` checks the success flag but no matching release is visible in the inspected view lifecycle.

This is a source-level resource-lifecycle concern. It may leave extensions active longer than intended; the exact lifetime and consequences depend on the platform API and process lifecycle. It is not evidence that the handle grants broader rights than the underlying token allows.

### Additional native cleanup concern

In `worse_query.m`, the symlink-creation failure branch returns after `dlclose(mgr)` without calling the existing `clean_symlink(group)` helper and without visibly freeing the created query or releasing the XPC identifier. The cache path has already been removed immediately before the symlink attempt. This is a concrete cleanup/error-path defect to review. It can affect the app group's cache directory state; it does not demonstrate a sandbox escape by itself.

## Comparison with the newly surfaced PoC

The public repository https://github.com/reyyanbereka2010-dotcom/evenworse_query describes a class-7 part-path / symlink issue and includes a standalone PoC that attempts to obtain and consume a sandbox extension token, then perform directory-listing and file-read checks.

The overlap with Erosion is not merely terminology: both source trees use the ContainerManager class-7 query family, an App Group context, a part-path query, a symlink-based path substitution, and sandbox-extension token handling.

Limits:
- The newer PoC has its own flags, target selection, bounded query behavior, and explicit test/reporting flow. Do not assume its exact results transfer to Erosion without validating the relevant OS build and call path.
- The newer PoC's README and source are author-provided claims/code, not an independent Apple confirmation.
- The existence of a successful token in code does not establish that every requested target is reachable or readable.
- Erosion's Foundation readability/writability checks are not equivalent to a demonstrated successful read/write of protected file contents.

## Existing device observations

The user's reported device is iPhone13,2 running iOS 27.0 with Erosion 1.0 Release. Earlier observations recorded Erosion displaying selected SystemGroup container names and metadata. The user also reported opening certain MobileContainerManager metadata plist files.

Those observations are consistent with access to some container metadata, but they do not establish unrestricted access to protected service payloads, another app's private data, root, kernel access, or a full jailbreak. No test of the new standalone PoC was performed on the user's primary phone.

## Assessment

**Finding:** High-priority source-level overlap with a publicly described ContainerManager class-7 symlink/part-path sandbox-extension technique. Multiple Erosion workflows invoke the wrapper, including a generic user-directed file-operations screen.

**Additional findings:** Several call sites do not visibly release successful extension handles; `getBIDFromXattr` has an early-return release omission; and the native symlink-creation failure branch has incomplete cleanup.

**Confidence:** High for the code-pattern overlap and call-site mapping. The full impact claimed by the newly surfaced PoC remains unverified on the user's exact device/build.

**Impact requiring maintainer validation:** Whether the vulnerable query behavior permits a sandboxed Erosion process to obtain extension access to containers beyond its intended authorization boundary, and what read/write operations are actually possible under the resulting extension on supported OS versions.

## Safe next steps

1. Report the source comparison and call-site map to Erosion's maintainers with exact source references.
2. Ask maintainers to review whether the class-7 part-path query should be removed or replaced with a supported, narrowly scoped access mechanism.
3. Audit every successful `grantAccess(path:)` call for least-privilege scope and balanced release; use structured cleanup so every positive handle is released on all exit paths.
4. Repair the native error path so failed symlink creation restores the App Group cache directory and releases all already-created resources.
5. Validate any fix in an isolated test application and disposable test containers, using harmless marker files only.
6. Do not run the standalone PoC or probe protected service data on the user's primary iPhone.
7. Keep the separate archive path-traversal finding distinct: it is a confirmed write outside Erosion's intended temporary extraction subfolder, but still inside Erosion's app container.

## Scope exclusions

This review does not claim:
- an iOS sandbox escape independently reproduced by this audit;
- arbitrary read/write access to all app containers or SystemGroups;
- root, kernel compromise, persistence, or a jailbreak;
- successful access to personal records, credentials, Bluetooth pairing databases, diagnostics, analytics, or power telemetry.
