# iOS ZIP Reproduction App

A minimal iOS device app that checks the ZIP expansion-accounting behavior already reproduced by the macOS harness.

## What it does

- Creates a synthetic 65,536-byte payload in the app's own temporary directory.
- Creates a ZIP archive with ZIPFoundation 0.9.21.
- Changes only the central-directory uncompressed-size field to 1 byte.
- Runs metadata-only inspection with a 64-byte entry/aggregate budget.
- Calls `FileManager.unzipItem(at:to:)` and records the actual extracted byte count.
- Runs the bounded streaming extractor against the same fixture and records its rejection/cleanup behavior.
- Removes its temporary test directory after the run.

## Build

GitHub Actions workflow: `.github/workflows/ios-zip-repro.yml`

The workflow creates an **unsigned** device IPA. It is not signed for direct installation; install/sign it with the user's normal trusted sideloading workflow.

## Device test

1. Download the `IOSZipRepro-unsigned-IPA` artifact from the successful workflow run.
2. Sign/install it on a test iPhone.
3. Open **ZIP Repro** and tap **Run reproduction**.
4. Send back the complete on-screen output.

## Scope and limitations

The app uses only public APIs and app-owned temporary files. It does not import user-selected archives, access another app's container, invoke private APIs, attempt a sandbox escape, or modify the original app.

A reproduced 65,536-byte extraction confirms the archive metadata/output mismatch on that iOS device. It does **not** by itself prove a device crash, sustained device-wide denial of service, remote exploitability, code execution, or sandbox escape.
