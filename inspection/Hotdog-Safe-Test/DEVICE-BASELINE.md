# Device firmware baseline

## Observed device report
- Device identifier: iPhone13,2 (iPhone 12)
- SoC family: A14
- Architecture reported by app: iPhone13,2
- OS string: Version 27.0 (Build 24A5355q)
- Environment: physical device
- UID: 501
- Safe diagnostics: 7 PASS / 0 FAIL

## Firmware identification
Build 24A5355q is listed in public firmware catalogs as **iOS 27.0 beta 1**. It is not the public iOS 27.0 release build. The precise build number is therefore more useful than the marketing version alone.

## Research boundaries
This baseline is identification data, not evidence of a vulnerability. The app has only tested its own container and normal file operations. It has not tested access to other apps, escaped the sandbox, or obtained elevated privileges.

Before making a compatibility claim:
1. Reconfirm the exact build number in Settings > General > About.
2. Compare that build against Apple's security advisories and public vulnerability status.
3. Keep testing non-invasive and limited to a device the owner controls.
4. Do not update or restore the test device until the owner has decided whether preserving this exact beta build is important; updates can change the security baseline.

No exploit code or bypass instructions are part of this diagnostic project.
