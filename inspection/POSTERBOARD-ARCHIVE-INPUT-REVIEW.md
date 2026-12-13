# PosterBoard and archive-input review

Date: 2026-12-13  
Repository: `snowDNS/Jalbreak-test`  
Reviewed source snapshot: `blobswap-commit-99d8e2e2f38c52ab5a96fd56082b70538ab7870b`  
Review branch: `audit/appstate-token-lifecycle`

## Scope

Static review of the archived `poster.swift`, `tendies.swift`, `PosterView.swift`, `TendiesView.swift`, `AppState.swift`, and `keepalive.swift`, plus the pinned ZIPFoundation dependency. This is source-level analysis and controlled testing of an isolated validator only. No exploit, sandbox bypass, cross-app access, or modification of system data was attempted.

## Findings

### PB-01 — Archive and download processing has no explicit resource budgets

**Status:** Confirmed missing defensive limits in the reviewed call path; denial-of-service impact remains unverified.  
**Priority:** Medium hardening issue; not currently a demonstrated security vulnerability.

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
- A very large catalog response, download, or highly compressed archive could consume excessive memory, disk space, or processing time.
- The archive must enter the app's import path; this is not evidence of remote code execution or access outside the app's authorized filesystem scope.
- Actual impact depends on platform resource limits, ZIPFoundation behavior, and whether an attacker can control an archive that a user imports. No crash, device-wide denial of service, or repeatable resource-exhaustion impact has been demonstrated.

Recommended hardening:
- Enforce maximum catalog and archive download sizes before buffering.
- Stream downloads to a temporary file with a byte ceiling.
- Inspect archive entry count and declared expanded sizes before extraction; enforce aggregate and per-entry limits during extraction.
- Cancel work when limits are exceeded and always remove temporary extraction directories.

### PB-01 validation work — isolated archive-budget harness

An isolated Swift Package at `tests/PosterArchiveHarness` exercises ZIPFoundation 0.9.21 against synthetic archives in temporary test directories. It covers compressed archive size, entry count, per-entry and aggregate expanded size, unsafe paths, duplicate paths, symbolic links, and acceptance of a small ordinary archive.

The validator now checks the compressed file size before opening the archive and checks entry count incrementally rather than first creating a second metadata array. This is a candidate hardening component only; it is **not integrated into the archived app**. ZIPFoundation must still open the archive to expose its entries, so a production implementation also needs a download/file-size ceiling before archive parsing and must enforce expanded-byte limits during extraction, not only in a metadata preflight.

The initial harness run passed before the latest compressed-size preflight test was added. The latest CI run for the expanded test set is pending at the time of this report update. Passing these tests would validate the isolated guard's stated behavior, not prove the original app is exploitable or that the app has been fixed.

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

This pass found concrete hardening gaps around archive resource limits and descriptor validation, plus a low-priority keep-alive timer lifecycle defect. It did **not** establish an exploitable vulnerability, sandbox escape, privilege escalation, or cross-app data access.

The ZIPFoundation version check is important: the archived dependency is already newer than the fixed release for CVE-2023-39138, and the reviewed extraction call uses the library's destination-contained symlink default. The immediate next step is to finish the expanded synthetic test run, then design a small bounded extraction/cleanup test in a test-owned temporary directory. A security vulnerability should only be claimed if a controlled, repeatable impact is demonstrated through the real import path.
