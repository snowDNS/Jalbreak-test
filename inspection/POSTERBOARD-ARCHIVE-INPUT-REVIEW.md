# PosterBoard and archive-input review

Date: 2026-12-13  
Repository: `snowDNS/Jalbreak-test`  
Reviewed source snapshot: `blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b`  
Review branch: `audit/appstate-token-lifecycle`

## Scope

Static review of the archived `poster.swift`, `tendies.swift`, `PosterView.swift`, `TendiesView.swift`, `AppState.swift`, and `keepalive.swift`, plus controlled tests against the pinned ZIPFoundation 0.9.21 dependency. All test archives and extraction destinations are synthetic and owned by the test process. No sandbox bypass, cross-app access, or modification of system data was attempted.

## Findings

### PB-01 — Archive and download processing has no explicit resource budgets

**Status:** Confirmed missing defensive limits and a reproducible mismatch between declared ZIP size metadata and actual extracted bytes. Resource-exhaustion impact on a real iPhone remains unmeasured.  
**Priority:** Security-relevant resource-exhaustion weakness in a user-mediated import path; no device crash or broader denial of service has been demonstrated.

Evidence:
- `PosterView` exposes a document picker for multiple `.data` files and adds selected URLs to `state.poster_files`; the Apply action passes those URLs to `pb.apply(at:)`. This establishes a user-mediated path for externally supplied archives.
- `TendiesView` also downloads catalog entries and passes the resulting local archive URL to the same import list.
- `tendies_service.fetch(from:)` uses `URLSession.shared.data(from:)` and decodes the complete catalog response without an application-level response-size limit.
- `download_tendies(_:)` similarly buffers the complete archive response before writing it.
- `pb.unzip(_:)` reads the complete selected archive into `Data`, creates a temporary destination, and calls `FileManager.unzipItem` without an explicit entry-count, expanded-size, or per-entry-size budget.
- `pb.apply(at:)` recursively enumerates extracted content and copies discovered descriptor folders.

Input/reachability assessment:
- A user can select an externally supplied data file through the document picker. The archive path is therefore not limited to the built-in catalog.
- The built-in catalog URLs are fixed to the public `SerStars/Nugget-Wallpapers` GitHub raw-content repository in this snapshot. A remote attacker would need control of that content/source or need to persuade a user to import a supplied archive; arbitrary remote reachability is not established by this code alone.

Impact assessment:
- A controlled regression test creates a ZIP containing 65,536 bytes, then changes only the central-directory uncompressed-size field to 1 byte. With a 64-byte per-entry and aggregate metadata budget, `ArchiveBudget.inspect` accepts the archive because it trusts the declared size.
- The same fixture passed to ZIPFoundation 0.9.21 `FileManager.unzipItem(at:to:)` produces the full 65,536-byte file. This is a reproducible 65,536:1 difference between the declared uncompressed size and actual output in the exact extraction API used by the archived app.
- The bounded streaming extractor rejects the same fixture as soon as the actual decompressed chunk exceeds 64 bytes and removes its temporary destination.
- This confirms that a metadata-only preflight cannot enforce an expansion budget and that the archived app's unbounded `unzipItem` call has no application-level output ceiling. It does not by itself prove a device crash, sustained device-wide denial of service, remote exploitability, code execution, or access outside the app's authorized filesystem scope.
- The import path is user-mediated: a user must select an external archive or import a catalog item. Real-device resource impact and practical attacker delivery remain untested.

Recommended hardening:
- Enforce maximum catalog and archive download sizes before buffering.
- Stream downloads to a temporary file with a byte ceiling.
- Inspect archive entry count and declared expanded sizes before extraction; enforce aggregate and per-entry limits during extraction.
- Cancel work when limits are exceeded and always remove temporary extraction directories.

### PB-01 validation work — isolated archive-budget harness

An isolated Swift Package at `tests/PosterArchiveHarness` exercises ZIPFoundation 0.9.21 against synthetic archives in temporary test directories. The suite has **11 passing tests**, including compressed archive size, entry count, per-entry and aggregate expanded size, unsafe paths, duplicate paths, symbolic links, ordinary extraction, failure cleanup, and a forged central-directory size fixture.

The key regression test demonstrates that metadata preflight accepts a 65,536-byte payload declared as 1 byte under a 64-byte budget, while `FileManager.unzipItem` writes all 65,536 bytes. A second test verifies that the bounded streaming extractor rejects the same fixture and removes the destination directory. The test run is green on GitHub Actions macOS ARM64: [run 49089135471](https://github.com/snowDNS/Jalbreak-test/actions/runs/49089135471), commit `d89db65b8673da9fbdbf037ec25fa56ac2dde8af`.

The bounded extractor is a candidate hardening component only; it is **not integrated into the archived app**. It counts actual decompressed chunks and caps per-entry and aggregate output. The original app still uses the unbounded `FileManager.unzipItem` call. The test proves the size-accounting gap and a reproducible output-budget bypass, but not a real-device crash or device-wide denial of service.

### PB-02 — Imported descriptor structure is weakly validated before copy

**Status:** Static validation gap; security impact unconfirmed.  
**Priority:** Low-to-medium hardening issue.

Evidence:
- `find_descriptors(in:)` accepts folders based on directory names and, in one path, the presence of a marker filename.
- `descriptor_folders(in:)` returns child entries without validating a descriptor schema or requiring an expected set of regular files.
- `write_descriptor(at:container:ext:)` copies the selected folder into the PosterBoard extension data tree.
- The extension directory name can originate from the imported archive's directory structure in the container-layout branch.

Impact assessment:
- Malformed or unexpected descriptor data may be copied into the destination and could cause import failures, corrupted wallpaper metadata, or unexpected behavior in the consuming component.
- The reviewed code does not establish that arbitrary imported descriptor content can execute code or cross a process sandbox boundary.

Recommended hardening:
- Validate extension identifiers against a small explicit allowlist.
- Validate descriptor schema, required files, file types, and bounded sizes before any copy.
- Reject symlinks and special files in descriptor payloads unless explicitly required and safely handled.
- Stage and validate all descriptors before writing any of them, so a failed import does not leave a partial update.

### ZIPFoundation dependency check — known path traversal issue is not applicable by version alone

The archived project pins ZIPFoundation **0.9.21** (revision `e7048f0569f0ba37df26f8357f560b9d25e9a284`). The historical CVE-2023-39138 affected versions before 0.9.18; therefore the pinned version is beyond that fixed-version threshold.

The 0.9.21 implementation of `FileManager.unzipItem` validates extracted entry paths and defaults `symlinksValidWithin` to the destination directory. The call in `poster.swift` uses that default. Consequently, this review does **not** report the historical ZIPFoundation Zip Slip issue as present in this snapshot.

References:
- https://github.com/advisories/GHSA-c2cc-3569-6jh2
- https://github.com/weichsel/ZIPFoundation/releases
- https://raw.githubusercontent.com/weichsel/ZIPFoundation/0.9.21/Sources/ZIPFoundation/FileManager%2BZIP.swift

### KA-01 — Keep-alive timer can be orphaned if player creation fails

**Status:** Static lifecycle defect; runtime reproduction not performed.  
**Priority:** Low reliability/resource-management issue.

Evidence:
- `live()` guards only on `_player != nil`.
- If `AVAudioPlayer(data:)` fails, `_player` remains nil but a repeating timer is still scheduled and stored in `_timer`.
- A subsequent `live()` call can schedule another timer and overwrite the only stored timer reference.
- `let_die()` invalidates only the currently referenced timer.

Impact assessment:
- Under repeated initialization failures, older repeating timers may remain scheduled and cannot be invalidated through the current global reference.
- This is a resource/lifecycle concern, not evidence of a privilege boundary violation.

Recommended hardening:
- Do not schedule the timer unless player creation and playback startup succeed.
- Track the running state independently and make startup idempotent.
- Keep all timer handles in a lifecycle owner and invalidate them on shutdown.

## Overall conclusion

This pass found a reproducible archive expansion accounting weakness in the exact ZIPFoundation extraction API used by the archived import path, in addition to descriptor-validation gaps and a low-priority keep-alive timer lifecycle defect. The demonstrated impact is bounded to the test: 65,536 actual bytes are extracted despite a 1-byte central-directory declaration and a 64-byte metadata budget. This supports reporting PB-01 as a confirmed resource-limit bypass in the import path, with user interaction required. It does **not** establish a real-device crash, device-wide denial of service, remote unauthenticated exploitability, sandbox escape, privilege escalation, code execution, or cross-app data access.

The ZIPFoundation version check remains important: the archived dependency is newer than the fixed release for CVE-2023-39138, and the reviewed extraction call uses the library's destination-contained symlink default. The new bounded streaming extractor rejects the controlled mismatch and cleans up its temporary output, but it is a candidate fix only and has not been integrated into the archived app. The next step is to validate the bounded extraction design against additional malformed-but-small fixtures, then prepare a minimal patch proposal for the import path.
