# Poster Archive Harness

This package tests archive metadata and bounded extraction behavior using ZIPFoundation 0.9.21, the version pinned by the archived project.

## Coverage

- Inspects synthetic ZIP files created inside a temporary test directory.
- Rejects archives above the configured compressed-size and entry-count limits.
- Rejects individual entries and aggregate expanded content above configured byte limits.
- Rejects absolute paths, parent traversal components, duplicate paths, and symbolic links.
- Reproduces a central-directory size mismatch: a 65,536-byte payload declared as 1 byte passes metadata-only inspection with a 64-byte budget, while ZIPFoundation 0.9.21 `FileManager.unzipItem` writes all 65,536 bytes.
- Verifies that the bounded streaming extractor rejects the same payload as soon as actual output exceeds the configured limit and removes its temporary destination.
- Confirms ordinary synthetic archives still extract successfully.

## Latest verified run

GitHub Actions macOS ARM64 run [49089135471](https://github.com/snowDNS/Jalbreak-test/actions/runs/49089135471): **11 tests passed, 0 failures**.

## Important boundary

The regression fixture and all extraction outputs are synthetic and confined to temporary directories owned by the test process. The harness does not modify the archived app or access PosterBoard/system containers. The bounded extractor is a candidate hardening component, not yet integrated into the archived app.

The result demonstrates a reproducible mismatch between declared ZIP size metadata and actual decompressed output in the extraction API used by the archived import path. It does not demonstrate a real-device crash, device-wide denial of service, remote unauthenticated exploitability, sandbox escape, privilege escalation, code execution, or cross-app access.

## Run

```sh
swift test
```

GitHub Actions runs the suite on macOS with the same Swift Package command.
