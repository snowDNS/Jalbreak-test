# Erosion / ContainerManager class-7 overlap review

Date: 2026-12-14

## Executive summary

A source-level comparison found that Erosion 1.0 contains the same central ContainerManager access pattern described by the public `evenworse_query` proof of concept: an app-group-scoped class-7 query, a part-3 query, a symlink in the app group's cache location, retrieval of a container result, copying a sandbox extension token, and consuming that token.

This is a strong technical overlap and makes the ContainerManager path a priority for maintainer review. It is **not**, by itself, independent confirmation that the newer PoC's full claimed cross-container/SystemGroup impact works on every iOS build, nor proof that Erosion 1.0 successfully read arbitrary protected payloads on the user's device.

## Erosion source reviewed

Repository: https://github.com/jailbreakdotparty/Erosion

Files:
- `Erosion/Exploits/worse_query.m`
- `Erosion/Exploits/WorseQuerySwift.swift`
- `Erosion/Exploits/worse_query.h`
- `Erosion/Erosion.entitlements`

The native Erosion implementation visibly:
- configures ContainerManager query class 7;
- configures part 3;
- uses the Erosion App Group identifier;
- temporarily replaces the App Group's `Library/Caches` entry with a symbolic link to a caller-supplied target;
- obtains a ContainerManager query result and copies a sandbox token;
- consumes the token and returns the resulting handle.

The Swift wrapper exposes this through `grantAccess(path:)` and selects an alternate query flag value for a specific iOS 26 AppGroup-path condition. The app entitlement file declares an App Group entitlement.

## Comparison with the newly surfaced PoC

The public repository https://github.com/reyyanbereka2010-dotcom/evenworse_query describes a class-7 part-path / symlink issue and includes a standalone PoC that attempts to obtain and consume a sandbox extension token, then perform directory-listing and file-read checks.

The overlap with Erosion is not merely terminology: both source trees use the ContainerManager class-7 query family, an App Group context, a part-path query, a symlink-based path substitution, and sandbox-extension token handling.

Differences and limits:
- The newer PoC has its own flags, target selection, bounded query behavior, and explicit test/reporting flow. Do not assume its exact results transfer to Erosion without validating the relevant OS build and call path.
- The newer PoC's README and source are author-provided claims/code, not an independent Apple confirmation.
- The existence of a successful token in code does not establish that every requested target is reachable or readable.
- Erosion's wrapper also performs separate Foundation readability/writability checks; those checks are not equivalent to a demonstrated successful read of protected file contents.

## Existing device observations

The user's reported device is iPhone13,2 running iOS 27.0 with Erosion 1.0 Release. Earlier observations recorded Erosion displaying selected SystemGroup container names and metadata. The user also reported successful opening of certain MobileContainerManager metadata plist files.

Those observations are consistent with access to some container metadata, but they do not establish unrestricted access to protected service payloads, another app's private data, root, kernel access, or a full jailbreak. No test of the new standalone PoC was performed on the user's primary phone.

## Assessment

**Finding:** High-priority source-level overlap with a publicly described ContainerManager class-7 symlink/part-path sandbox-extension technique.

**Confidence:** High for the code-pattern overlap, because the relevant Erosion implementation is directly present in the public source. Not independently confirmed for the full impact claimed by the newly surfaced PoC on the user's exact device/build.

**Impact requiring maintainer validation:** Whether the vulnerable query behavior permits a sandboxed Erosion process to obtain extension access to containers beyond its intended authorization boundary, and what read/write operations are actually possible under the resulting extension on supported OS versions.

## Safe next steps

1. Preserve the source comparison and report it to Erosion's maintainers with the exact source references above.
2. Ask maintainers to review whether the class-7 part-path query should be removed or replaced with a supported, narrowly scoped access mechanism.
3. Validate any fix in an isolated test application and disposable test containers, using harmless marker files only.
4. Do not run the standalone PoC or probe protected service data on the user's primary iPhone.
5. Keep the separate archive path-traversal finding distinct: it is a confirmed write outside Erosion's intended temporary extraction subfolder, but still inside Erosion's app container.

## Scope exclusions

This review does not claim:
- an iOS sandbox escape independently reproduced by this audit;
- arbitrary read/write access to all app containers or SystemGroups;
- root, kernel compromise, persistence, or a jailbreak;
- successful access to personal records, credentials, Bluetooth pairing databases, diagnostics, analytics, or power telemetry.
