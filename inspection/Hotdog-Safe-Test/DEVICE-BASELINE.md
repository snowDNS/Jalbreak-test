# Device firmware baseline

## Observed device report
- Device identifier: iPhone13,2 (iPhone 12)
- SoC family: A14
- Architecture reported by app: iPhone13,2
- OS string: Version 27.0 (Build 24A5355q)
- Environment: physical device
- UID: 501
- Safe diagnostics: **9 PASS / 0 FAIL**

## Confirmed runtime observations
- Bundle identifier: `com.snowdns.hotdogsafetest`
- Public `copyfile` symbol resolves in the current process.
- Runtime image reported by `dladdr`: `/usr/lib/system/libcopyfile.dylib`.
- The app-owned-file `copyfile` smoke test successfully copied file data and cleaned up its test files.
- Documents and Caches remained inside the app data container; temporary directory checks and app-owned read/write tests passed.

## Firmware identification
Build 24A5355q is listed in public firmware catalogs as **iOS 27.0 beta 1**. It is not the public iOS 27.0 release build. The precise build number is therefore more useful than the marketing version alone.

## Research boundaries
This baseline is identification and normal-API test data, not evidence of a vulnerability. The app has only tested its own container and normal file operations. It has not tested access to other apps, escaped the sandbox, or obtained elevated privileges.

Before making a compatibility claim:
1. Reconfirm the exact build number in Settings > General > About.
2. Compare that build against Apple's security advisories and public vulnerability status.
3. Keep testing non-invasive and limited to a device the owner controls.
4. Do not update or restore the test device until the owner has decided whether preserving this exact beta build is important; updates can change the security baseline.

No exploit code or bypass instructions are part of this diagnostic project.

## Public exploit compatibility research (checked 2026-12-12)

- The public `bad_query` repository describes its PoC as supporting iOS 26.0–26.6.1 and **iOS 27.0 beta 4**. It does not claim support for this device's iOS 27.0 beta 1 build (24A5355q).
- The public `Erosion` project describes `worse_query` support for iOS 27.0–27.2.1, but its README does not explicitly identify build 24A5355q / iOS 27.0 beta 1 as tested. That broad version range is not sufficient proof of compatibility with this beta build.
- Therefore, no public source reviewed so far establishes that either PoC works on this exact firmware and device combination.
- A sandbox-escape PoC is not itself a complete jailbreak. It does not automatically provide kernel privileges, persistence, or a full bootstrap.

References:
- Apple Developer: iOS 27.0 beta build 24A5355q, released 2026-06-08: https://developer.apple.com/news/releases/release-20260608b/
- bad_query PoC: https://github.com/forcequitOS/bad_query
- Erosion compatibility statement: https://github.com/jailbreakdotparty/Erosion
- iPhone 12 firmware history: https://ipswbeta.dev/ios/27.x/iPhone13%2C2

Research conclusion: compatibility with this exact beta remains **unconfirmed**. Do not run exploit code or claim a sandbox escape based solely on a nearby version number.
