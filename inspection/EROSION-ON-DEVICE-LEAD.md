# On-Device iOS 27 Lead: Erosion / worse_query

Date: 2026-12-13

## Why this lead matters

AirLift is a paired-host PoC and is not viable in the current iPhone-only setup. Erosion is a separate iOS application that publicly describes itself as an on-device iOS customization toolbox using the `worse_query` sandbox escape. Its published support matrix includes iOS 27.0–27.2.1 and iOS 27.3 beta 1.

Upstream:
- Project: https://github.com/jailbreakdotparty/Erosion
- Official project/download page: https://jailbreak.party/erosion/

## Published claims and limitations

The Erosion README states:
- Supported: iOS/iPadOS 27.0–27.2.1.
- Also supported: iOS/iPadOS 27.3 beta 1 (24C5037i).
- `worse_query` was patched in iOS/iPadOS 27.3 beta 2 (24C5049d).
- The project is a customization toolbox; the README does not claim a general-purpose jailbreak.
- The project warns that use may cause data loss and recommends a backup.

These are upstream project claims. This repository has not independently tested Erosion on the user's device, verified the IPA signature, or validated its behavior on a specific device/build.

## iPhone-only feasibility

Unlike AirLift, Erosion is packaged as an iOS app and does not document a paired Mac as a runtime dependency. The official project page links a release IPA. Therefore it is a plausible iPhone-only research lead **if the user already has a working on-device IPA installation/signing method**.

Downloading an IPA is not the same as installing it. iOS does not install arbitrary IPA files directly from Files or a-Shell. Do not claim that a-Shell alone can install or sign it. If no working on-device signer is available, this lead is not installable under the current constraints without arranging a legitimate signing/install path.

## Verification required before relying on it

1. Record the exact iOS version and build from Settings → General → About.
2. Confirm the exact device model identifier.
3. Obtain the IPA only from the official Erosion project page linked above; avoid mirrors.
4. Verify release identity/signature and inspect the app's requested permissions before installation.
5. Preserve a current backup. Do not test on irreplaceable data.
6. Treat the result as an app-specific customization/sandbox capability, not proof of kernel R/W, root, persistence, or a full jailbreak.

## Project decision

Prioritize source review and compatibility triage of Erosion as an on-device lead. Do not port AirLift to a-Shell. Do not claim that Erosion is a full jailbreak or that it works on a device/build until the exact configuration has been checked and the result independently observed.
