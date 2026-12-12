# Hotd0g Safe Test (clean-room diagnostic shell)

This is a deliberately isolated SwiftUI diagnostic screen. It does **not** include or call the original Hotd0g shim, XPC service, bookmark manipulation, inode sweep, PhotosFileProvider traversal, or sandbox-extension APIs.

## What it checks
- iOS version/build string, bundle identifier, process UID, environment, and hardware identifier.
- Whether this app's Documents and Caches directories resolve inside its own data container.
- Whether the app-provided temporary directory exists and is a directory.
- Harmless write/read-back and cleanup checks in this app's own Documents and temporary directories.
- Read-only dynamic-loader lookup of the public `copyfile` symbol in the current app process, including the image path reported by `dladdr`.
- A harmless `copyfile` smoke test that copies data between two files created inside this app's own Documents directory, verifies the bytes, and cleans up.

## Confirmed device baseline
A user-run test on an iPhone 12 (iPhone13,2) reported:
- OS: Version 27.0 (Build 24A5355q)
- Environment: physical-device build
- UID: 501
- Bundle: `com.snowdns.hotdogsafetest`
- Diagnostics: **10 PASS, 0 FAIL**
- `copyfile` symbol resolved in the current process.
- Runtime image reported for the symbol: `/usr/lib/system/libcopyfile.dylib`.
- Runtime Mach-O UUID read from the loaded image: `C6A37537FCD93962A7298C3AF3704D51`.
- `copyfile` successfully copied app-owned file data and the smoke-test files were cleaned up.

This is a successful physical-device diagnostic run on the exact project target. It confirms normal API availability and operation for files owned by this app; it does not demonstrate that the library contains a vulnerable implementation.

**Firmware note:** build `24A5355q` is the project's exact iOS 27.0 beta 1 target. Keep the full build identifier with every observation; do not infer exploitability from the version label alone.

## Current research status
- The diagnostic app has **not** demonstrated a sandbox escape, kernel privilege escalation, or jailbreak.
- No exploit is included in this target.
- The successful `copyfile` lookup and app-owned-file smoke test are baseline observations, not a vulnerability test.
- The next stage is read-only component provenance and public-source correlation. Any security claim must be supported by evidence tied to the exact device model and build.

## Integration
1. Create a new iOS App project in Xcode (SwiftUI, Swift).
2. Replace the generated ContentView.swift with the supplied file.
3. Keep the generated app entry point (@main App) from Xcode.
4. Build and run on a test device. This is a safe diagnostics shell, **not a jailbreak** and does not validate the Hotd0g vulnerability.

Do not add the original HotdogShim.m or its bridging header to this safe target.

## Read-only copyfile symbol provenance check

The diagnostics performs a dynamic-loader lookup for the public `copyfile` symbol in the current app process and, when available, reports the loaded image path returned by `dladdr`.

- It does not use the symbol lookup to inspect protected system paths.
- It does not inspect another app's container or attempt a sandbox escape.
- The observed `/usr/lib/system/libcopyfile.dylib` path identifies the image reported by the runtime loader on this device/build.
- A successful lookup does **not** prove that the iOS 27 beta 1 implementation is vulnerable or that CVE-2026-86966 is reachable.

## App-owned-file copyfile smoke test

The app creates source and destination files in its own Documents directory, calls the public `copyfile` API to copy file data, compares the resulting bytes, and removes the test files.

- Test scope is limited to files created by this app inside its own sandbox.
- It does not use symlinks to target protected locations.
- It does not access system files or another app's container.
- A passing result confirms ordinary copy behavior for this controlled input only; it is not evidence of CVE-2026-86966 exploitability.

## Evidence record

Keep the following values together when collecting further results:
- Device: `iPhone13,2`
- OS build: `24A5355q`
- Bundle ID: `com.snowdns.hotdogsafetest`
- Symbol image: `/usr/lib/system/libcopyfile.dylib`
- Latest user-run diagnostics: **10 PASS / 0 FAIL**
- Scope: current process and this app's own sandbox only

## Continuous-integration build validation

GitHub Actions run [48977331912](https://github.com/snowDNS/Jalbreak-test/actions/runs/48977331912) completed successfully for commit `adbc1974a7252d882caff0d4bb990d14f8e67092`.

- iOS Simulator build: success.
- Physical-device `iphoneos` Release build: success.
- Unsigned IPA packaging: success.
- Uploaded artifacts: `HotdogSafeTest-iOS-Simulator` and `HotdogSafeTest-unsigned-IPA`.

The device IPA artifact is unsigned and is not installable as-is; signing and a matching provisioning profile are still required.

## Loaded libcopyfile Mach-O identity — physical-device confirmation

A follow-up user-run test on the same iPhone 12 and exact iOS 27.0 beta 1 build successfully parsed the `LC_UUID` from the Mach-O image identified by the runtime loader:

- Device: `iPhone13,2`
- OS build: `24A5355q`
- Loaded image: `/usr/lib/system/libcopyfile.dylib`
- Mach-O UUID: `C6A37537FCD93962A7298C3AF3704D51`
- Diagnostics: **10 PASS / 0 FAIL**
- Scope: current process and this app's own sandbox only.

This is a user-reported on-device runtime observation, not an independently extracted or cryptographically verified firmware file. The UUID identifies the loaded Mach-O image; it does not establish a vulnerable version or CVE status. The next provenance step is to correlate this exact UUID against a model-matched `iPhone13,2 / 24A5355q` firmware artifact or authoritative build metadata.

## Offline Mach-O UUID verifier

A read-only helper is available at [tools/verify_macho_uuid.py](tools/verify_macho_uuid.py). It accepts an already extracted thin Mach-O image, prints its UUID and SHA-256, and compares the UUID with the physical-device observation above.

After extracting `libcopyfile.dylib` from the target dyld shared cache, run:

```sh
python3 inspection/Hotdog-Safe-Test/tools/verify_macho_uuid.py ./ios27-beta1-libcopyfile/libcopyfile.dylib
```

To compare a different known UUID, pass `--expected-uuid UUID`. Exit code 0 means the UUID matches; 1 means it does not; 2 means the file could not be parsed. The helper does not download firmware, extract caches, or access the device. It supports thin 32-bit/64-bit Mach-O images; if the extracted file is a universal/fat image, first select/extract the required architecture with an Apple or IPSW inspection utility.

A matching UUID would link the extracted image's build identity to the on-device observation. Record the printed SHA-256 and the exact IPSW/build provenance separately. Neither a UUID nor a hash alone proves CVE-2026-86966 or exploitability.
