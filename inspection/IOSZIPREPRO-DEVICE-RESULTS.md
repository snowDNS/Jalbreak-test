# iOS ZIP Reproduction — Device Results

Date: 2026-12-13
Device OS: iOS 27.0
ZIPFoundation: 0.9.21

## Test identity

- ZIP Repro app identifier supplied by tester: `com.snowdns.IOSZipRepro.UZU7QGJNVY`
- Synthetic archive fixture: `payload.bin`
- Actual synthetic payload size: 65,536 bytes
- Mutated central-directory uncompressed-size value: 1 byte
- Fixture and extraction outputs are created only in the app's own temporary directory and removed after the test.

## Observed device output

```text
DEVICE: iOS 27.0
ZIPFoundation: 0.9.21
Synthetic payload: 65536 bytes
Central-directory uncompressed size: 1 byte

METADATA PREFLIGHT: ACCEPTED (expected for this fixture)
LEGACY unzipItem: extracted 65536 bytes
LEGACY RESULT: REPRODUCED
BOUNDED EXTRACTOR: REJECTED: entryTooLarge("payload.bin")
BOUNDED DESTINATION CLEANED: true

All test files were created under this app's temporary directory and removed after the run.
This demonstrates archive expansion accounting behavior only; it does not demonstrate a device crash, system-wide DoS, remote exploit, or sandbox escape.
```

## Interpretation

The device run reproduced the metadata-versus-actual-output mismatch for this controlled synthetic fixture: the metadata preflight accepted the entry based on its declared size, while the legacy extraction call produced the full 65,536-byte payload. The bounded extractor rejected the entry and removed its destination.

This is evidence of archive expansion accounting behavior on the tested device and OS version. It is not evidence of a device crash, sustained system-wide denial of service, remote exploitability, code execution, privilege escalation, or sandbox escape.

## Reproducibility requirements for future ZIP Repro builds

Keep the same ZIP Repro app identity/configuration and the same deterministic fixture:
- `payload.bin`, 65,536 bytes;
- central-directory uncompressed-size field set to 1 byte;
- ZIPFoundation 0.9.21 unless a separately documented version comparison is intended;
- app-owned temporary directory only;
- clean temporary outputs after each run.

Do not silently change the fixture or app identity between comparison builds. Record any intentional change as a separate test variant.
