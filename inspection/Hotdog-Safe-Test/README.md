# Hotd0g Safe Test (clean-room diagnostic shell)

This is a deliberately isolated SwiftUI diagnostic screen. It does **not** include or call the original Hotd0g shim, XPC service, bookmark manipulation, inode sweep, PhotosFileProvider traversal, or sandbox-extension APIs.

## What it checks
- iOS version/build string, bundle identifier, process UID, environment, and hardware identifier.
- Whether this app's Documents and Caches directories resolve inside its own data container.
- Whether the app-provided temporary directory exists and is a directory.
- Harmless write/read-back and cleanup checks in this app's own Documents and temporary directories.

## Confirmed device baseline
A user-run test on an iPhone 12 (iPhone13,2, A14 / arm64e) reported:
- OS: Version 27.0 (Build 24A5355q)
- Environment: physical-device build
- UID: 501
- Diagnostics: 7 PASS, 0 FAIL

**Firmware note:** public firmware catalogs identify build 24A5355q as iOS 27.0 beta 1, not the public iOS 27.0 release build. Treat the exact build string as the target identifier; do not infer exploitability from the version label alone. Confirm the build on-device before any compatibility assessment.

## Current research status
- The diagnostic app has **not** demonstrated a sandbox escape, kernel privilege escalation, or jailbreak.
- No exploit is included in this target.
- The next stage is firmware-specific compatibility research using public advisories and reproducible, non-invasive tests. Any security claim must be supported by a verified affected build and a controlled proof of concept.

## Integration
1. Create a new iOS App project in Xcode (SwiftUI, Swift).
2. Replace the generated ContentView.swift with the supplied file.
3. Keep the generated app entry point (@main App) from Xcode.
4. Build and run on a test device. This is a safe diagnostics shell, **not a jailbreak** and does not validate the Hotd0g vulnerability.

Do not add the original Hotd0gShim.m or its bridging header to this safe target.
