# Erosion 1.0: iPhone13,2 On-Device Observation

Date: 2026-12-13

## Device and environment

- Device identifier reported by Erosion: iPhone13,2.
- iOS version reported by Erosion: 27.0.
- Previously recorded build for this device: 24A5355q.
- Erosion version: 1.0 (Release).
- App Group reported by Erosion: `group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY`.

## User-provided runtime log

The user supplied the following output (UUIDs and paths preserved as reported):

```text
[*] Erosion v1.0 (Release)
[*] Running on iOS 27.0, iPhone13,2
(wq) Using app group: group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY
(fs) trying to get container hashes with inode 100000...
(fs) pathleaking /var/mobile/Containers/Data/Application, max 100000
(fs) got 214 paths via pathleak
(fs) got match for com.apple.mobilephone: /var/mobile/Containers/Data/Application/7F68DC3F-C5E9-4787-9F66-FD137FE30668
(fs) got match for com.apple.PosterBoard: /var/mobile/Containers/Data/Application/667462D3-8B0F-499C-97D6-CCC909F251B7
(fs) pathleaking /var/mobile/Containers/Data/Application, max 100000
(fs) got 214 paths via pathleak
(fs) got match for com.apple.mobilephone: /var/mobile/Containers/Data/Application/7F68DC3F-C5E9-4787-9F66-FD137FE30668
(fs) got match for com.apple.PosterBoard: /var/mobile/Containers/Data/Application/667462D3-8B0F-499C-97D6-CCC909F251B7
(fs) pathleaking /var/mobile/Containers/Data/Application, max 7500000
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
```

## Follow-up runtime log: higher-range scans

The user subsequently reported:

```text
[*] Erosion v1.0 (Release)
[*] Running on iOS 27.0, iPhone13,2
(wq) Using app group: group.com.jbdotparty.Erosion.WQ.UZU7QGJNVY
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
(fs) pathleaking /var/mobile/Containers/Data/InternalDaemon, max 7500000
(fs) pathleaking /var/containers/Shared/SystemGroup, max 7500000
(fs) pathleaking /var/containers/Shared/SystemGroup, max 7500000
(fs) got 17 paths via pathleak
(fs) got 17 paths via pathleak
(fs) got 35 paths via pathleak
(fs) got 35 paths via pathleak
```

Interpretation limited to the supplied output:
- The InternalDaemon scan was started twice; no returned-path count for that namespace is shown.
- The Shared/SystemGroup scan returned counts of 17 and 35 paths in repeated output.
- The repeated lines may reflect repeated/parallel reporting; do not sum them as unique paths without inspecting the app's output semantics.
- This is path enumeration evidence only, not proof that those paths can be opened, read, or modified.

## What this establishes

- Erosion launched and reported the expected iOS version and device identifier.
- Its path-leak routine returned 214 paths in the Application container namespace.
- It reported matches for the Phone and PosterBoard container paths.
- It repeated the Application scan and then began higher-range scans for Application and InternalDaemon.

## What this does not establish

- The final two log lines only show that scans were started. They do not show that the higher-range scans completed or returned paths.
- No successful InternalDaemon match is present in the supplied log.
- This is not evidence of root, kernel read/write, persistence, arbitrary system-file access, or a full jailbreak.
- The observation is user-supplied and has not been independently reproduced by this repository.

## Next safe validation

1. In Erosion Settings, follow the official README's documented troubleshooting for missing PosterBoard/Dialer container hashes: raise Container Fetching Intensity and use the in-app re-fetch action.
2. Record whether PosterBoard and Dialer controls become enabled and whether the app's own file browser can list the already-discovered containers.
3. Keep testing to Erosion's documented UI and non-destructive read-only inspection. Do not edit/delete system files, access other apps' private data, or attempt persistence/root escalation on the primary phone.
4. If re-fetch still ends without additional matches, capture the complete log and stop rather than repeatedly increasing settings blindly.

## Upstream references

- Erosion README: https://github.com/jailbreakdotparty/Erosion/blob/main/README.md
- Official FAQ says greyed-out PosterBoard/Dialer tools mean required container hashes were not found; raise Container Fetching Intensity in Settings and re-fetch.


## Follow-up: SystemGroup container metadata inspection (user-provided)

The user used Erosion's File Browser on the same reported device and supplied screenshots and Text Viewer output.

### Browser enumeration

The SystemGroup list visibly included entries whose truncated labels corresponded to:
- `com.apple.powerlog`
- `com.apple.osanalytics`
- `com.apple.lsd.iconscache`
- `com.apple.bluetooth`
- `com.apple.geod`
- `com.apple.osanalytics` and other Apple SystemGroup identifiers.

The screenshots establish that the app UI displayed these directory entries. They do not independently establish that every listed directory can be opened or that its application data is readable.

### First metadata file: powerlog

The user opened a MobileContainerManager metadata plist associated with the SystemGroup container for `systemgroup.com.apple.powerlog`. The File Info screen reported:
- File name: `.com.apple.mobile_container_manager.metadata.plist`
- Size: 442 bytes
- UTType: `com.apple.property-list`
- POSIX mode: `0644`
- Owner/group shown: `root:wheel`
- Readable indicator: checked; writable and executable indicators: unchecked.

The user pasted a Text Viewer rendering beginning with the binary plist signature `bplist00` and containing these readable strings:
- `MCMMetadataContentClass`: `systemgroup.com.apple.powerlog`
- `MCMMetadataCreator`: `com.apple.PerfPowerServices`
- `MCMMetadataSchemaVersion`: `78`
- UUID-like value: `393E1C0B-2987-421E-B4EE-654B30FAB1DE`

### Second metadata file: osanalytics

The user then supplied another Text Viewer rendering beginning with `bplist00`, containing:
- `MCMMetadataContentClass`: `systemgroup.com.apple.osanalytics`
- `MCMMetadataCreator`: `com.apple.analyticsd`
- `MCMMetadataSchemaVersion`: `78`
- UUID-like value: `C118CD9E-29F5-4D8E-BF19-12B7804A37AC`

The associated screenshots showed a metadata plist of 442 bytes and POSIX mode `0644`, with owner/group `root:wheel`. The screenshots and copied text are user-provided observations, not independently acquired artifacts.

### Interpretation and limits

- These observations are consistent with reading the small MobileContainerManager metadata plist for at least two SystemGroup containers through Erosion's File Browser.
- Such metadata identifies the container class/identifier and creator; it is not the protected payload of the corresponding service.
- A file's owner being `root` does not mean the Erosion process is running as root.
- POSIX mode `0644` permits ordinary read access to the file; it does not demonstrate bypass of a denied permission.
- The user reported that opening a separate `Library` directory under `com.apple.lsd.iconscache` did not work; its File Info screen displayed mode `0000`. Another file in that container displayed mode `0600`. The File Info UI also showed inconsistent readable/writable/executable checkmarks for the `0000` directory, so those checkmarks should not be treated as authoritative.
- The evidence supports successful display of container metadata and at least two readable metadata plist contents. It does not establish access to protected service data, arbitrary file reads, writes, root, kernel access, persistence, or a full jailbreak.

### Next safe validation

If continuing, compare only another container's public-style MobileContainerManager metadata plist via the app's read-only viewer. Record the exact path, size, mode, and whether the content opens. Do not attempt to bypass mode `0000`/ `0600`, change permissions, or inspect personal records, credentials, or protected service data.


### Third metadata file: geod

The user subsequently opened and pasted a binary-plist text rendering for the SystemGroup container `systemgroup.com.apple.geod`. The visible strings include:
- Binary plist signature: `bplist00`
- `MCMMetadataContentClass`: `systemgroup.com.apple.geod`
- `MCMMetadataUUID`: `D37F70A4-3AE1-43FF-B0B6-3AF646A8AB10`
- `MCMMetadataCreator`: `com.apple.geod`
- `com.apple.MobileInstallation.ContentProtectionClass` appears among the plist keys/values.

The pasted rendering is a lossy text view of a binary plist; do not infer unambiguously aligned values for the remaining keys (including schema/version or protection-class numeric value) from this text alone. The prior Folder Info screenshot for the directory reported POSIX mode `0755`, owner `root`, and group `wheel`.

This adds a third user-reported example of opening a SystemGroup container's metadata plist. It remains evidence of metadata inspection, not access to geod's protected service data, root privileges, kernel access, or a jailbreak.

## Additional read-only observations — 2026-12-13

The user continued inspecting Erosion's File Browser on an iPhone13,2 running iOS 27.0. No files were modified, and service databases/logs were not opened or copied.

### Bluetooth SystemGroup

- Container metadata identified `systemgroup.com.apple.bluetooth`, creator `com.apple.bluetoothd`, UUID `CE436267-D548-4D5E-B90B-E04A5E5655D4`.
- Top-level entries reported: `Caches`, `Database`, and `Preferences`.
- Database listing included paired/other device database files and SQLite-style `-wal` / `-shm` sidecars. Some displayed sizes were 0 KB; other files were reported as approximately 29 KB and 108 KB.
- For the reported 29 KB and 108 KB files, File Info showed POSIX mode `0644`, owner `mobile`, group `nobody`; Readable and Writable were checked, Executable was not.
- No database contents were inspected. File names and sizes do not establish that Erosion can read their contents.

### osanalytics SystemGroup

- Metadata identified `systemgroup.com.apple.osanalytics`, creator `com.apple.analyticsd`, UUID `C118CD9E-29F5-4D8E-BF19-12B7804A37AC`.
- Top-level entries reported: `DiagnosticReports` and `Library`.
- `Library` contained `Cache`, `CoreAnalytics`, and `Preferences`.
- `DiagnosticReports` File Info was reported as mode `000`, owner/group `nobody`/ `nobody`, while the UI showed Readable, Writable, and Executable checked.
- `CoreAnalytics` was reported as mode `0770`, owner `_analyticsd`, group `_analyticsusers`, with all three UI indicators checked.
- No diagnostic reports, analytics payloads, or preference contents were opened.

### powerlog SystemGroup

- Metadata identified `systemgroup.com.apple.powerlog`, creator `com.apple.PerfPowerServices`, UUID `393E1C0B-2987-421E-B4EE-654B30FAB1DE`.
- Top-level entries reported: `Caches`, `Preferences`, `BatteryLife`, and `PerfPowerTelemetry`.
- `PerfPowerTelemetry` was reported as mode `0000`, owner/group `nobody`/ `nobody`, while the UI showed Readable, Writable, and Executable checked.
- `BatteryLife` contained `Archives`, `Quarantine`, `Debug`, `UpgradeLogs`, and files named `CurrentPowerlog.PLSQL`, `CurrentPowerlog.PLSQL-wal`, and `CurrentPowerlog.PLSQL-shm`. Reported sizes were 0 KB, 4.1 MB, and 66 KB respectively.
- `BatteryLife` was reported as mode `0755`, owner/group `mobile`/ `mobile`, with Readable, Writable, and Executable checked.
- No powerlog database, WAL/SHM sidecar, archive, or telemetry payload was opened or copied.

### Interpretation and limitations

These observations support that Erosion's File Browser can enumerate selected SystemGroup container paths and display some metadata, directory entries, and file sizes. They do **not** establish root execution, a general jailbreak, access to protected service payloads, or a successful POSIX-permission bypass. In particular, UI Readable/Writable/Executable indicators appeared alongside reported `000`/`0000` modes; treat that mismatch as an unresolved UI/metadata discrepancy, not proof of effective access. POSIX mode interpretation also depends on the process credentials and access-control mechanisms; no access test against protected contents was performed.

All inspection remained non-destructive and metadata/listing-only. Further work should preserve this boundary and avoid reading personal Bluetooth pairing records, diagnostic reports, analytics payloads, or power telemetry databases.

## Source-code review — Erosion File Info and worse_query (2026-12-13)

Reviewed the public source files:
- `Erosion/Exploits/WorseQuerySwift.swift`
- `Erosion/FileManager/Helpers/FileItemHelpers.swift`
- `Erosion/FileManager/Helpers/InfoHelpers.swift`
- `Erosion/FileManager/Viewers/InfoViewer.swift`
- `worse_query/worse_query.m`
- `worse_query/pathleak.m`

### Why POSIX mode and the three checkmarks can disagree

`FileItemHelpers.swift` populates the File Info fields independently:
- POSIX mode, owner, and group come from `FileManager.attributesOfItem(atPath:)`.
- Readable, Writable, and Executable come from separate calls to `isReadableFile(atPath:)`, `isWritableFile(atPath:)`, and `isExecutableFile(atPath:)`.

Therefore the three UI checkmarks are not derived from the POSIX mode string. A displayed `0000` plus checked indicators is a discrepancy between independent metadata/accessibility queries; it is not, by itself, proof that file contents were successfully read or that POSIX DAC was bypassed.

### How Erosion invokes worse_query

`InfoHelpers.swift` implements `getBIDFromXattr` by calling `wq.grantAccess(path: url.path)`, then attempting to read the `com.apple.containermanager.identifier` extended attribute when a positive handle is returned. This helper is called while constructing each `FileItem`.

`WorseQuerySwift.swift` calls the native `worse_query` function and then independently checks `FileManager.isReadableFile` and `isWritableFile`. It reports failure if either check is false. This is an app-level check, not a root check.

The reviewed native implementation creates a Container Manager query for the app's own App Group, points the App Group's `Library/Caches` location at the requested target using a temporary symbolic link, asks Container Manager for a sandbox token, consumes that token, then cleans up the temporary link. The returned handle is a sandbox extension handle. It is not a UID change, root credential, kernel patch, or general jailbreak.

### Potential handle-lifecycle issue to audit

In `getBIDFromXattr`, the positive handle is released after a successful extended-attribute read. If `getxattr` returns an error, the function returns `nil` before reaching `wq.releaseHandle(handle)`. This appears to leave a consumed sandbox-extension handle unreleased on that error path. This is a source-level observation requiring validation by the maintainers; no stress test or repeated handle accumulation was attempted on the user's device.

### pathleak distinction

The public `pathleak.m` implementation describes inode enumeration using `fsgetpath` and filters returned paths to direct children of the requested prefix. This is path discovery/enumeration; it is distinct from the separate `worse_query` sandbox-extension operation.

### Conclusion

The user's observations are consistent with Erosion using a sandbox extension to access selected container paths, while File Info displays POSIX attributes and independent FileManager access checks. The observations do not establish root, kernel read/write, or unrestricted access to protected service data. Continue with source-level, read-only analysis and do not test against private service databases or diagnostic payloads.

## Deeper native-source review — error paths and cleanup risks (2026-12-13)

Reviewed the current Erosion copies of `WorseQuerySwift.swift`, `worse_query.m`, and `pathleak.m`, and compared the native files with the upstream `forcequitOS/worse_query` versions.

### Confirmed behavior at a high level

- `pathleak` obtains the filesystem identifier for a requested directory and enumerates inode numbers through `fsgetpath`, retaining paths matching the requested prefix and immediate-child shape. This discovers names/paths; it does not itself grant file-content access.
- `worse_query` uses the app's own App Group container and Container Manager APIs to request a sandbox extension for a target path. It consumes the returned extension and returns a handle. This is a sandbox authorization mechanism, not a root credential or kernel jailbreak.
- Erosion's Swift wrapper then performs separate Foundation readability and writability checks. A successful extension handle alone is not proof that every later operation on the target will succeed.

### Additional source-level cleanup concerns (not device-tested)

1. In Erosion's `getBIDFromXattr`, the handle-release call is bypassed when `getxattr` fails after a positive handle was obtained. This may leave an extension handle unreleased on that error path.
2. In native `worse_query`, the App Group `Library/Caches` entry is removed before the temporary symlink is created. If symlink creation fails, that branch returns without calling the cleanup helper that recreates the Caches directory. This is a potential app-data integrity/cleanup issue in the error path.
3. The native code also has several early-return branches; cleanup behavior differs by branch. These are source-review findings, not proof that a failure occurred on the user's device.

Do not intentionally trigger these error paths on the user's phone. They could affect Erosion's own App Group cache state. Report findings to the maintainers with a minimal source reference instead of stress-testing or fault-injecting on a personal device.

### Scope boundary

No root escalation, kernel read/write, persistence, or access to private Bluetooth pairing records, diagnostics, analytics, or power telemetry was demonstrated. The next safe step is static review and responsible reporting, not trying additional protected containers or inducing exploit failures.



## File Browser and file-operation source audit (2026-12-13)

Reviewed the current public Erosion source files:
- `Erosion/FileManager/Browser/FileBrowserView.swift`
- `Erosion/FileManager/Browser/FileRow.swift`
- `Erosion/FileManager/Browser/FolderRow.swift`
- `Erosion/FileManager/Helpers/FileHelpers.swift`
- `Erosion/Handlers/Global/WriteHelpers.swift`
- `Erosion/Tweaks/OperationsView.swift`

### File Browser capabilities visible in source

The File Browser UI includes code paths for:
- listing folders and files, sorting, and searching;
- opening text/property-list previews and Quick Look previews;
- creating files, property lists, folders, and symbolic links;
- importing a file through the system file importer;
- renaming, compressing, extracting, duplicating, sharing/exporting, and deleting items;
- navigating to a path and requesting an access grant for a directory.

These are implemented UI/code paths, not proof that each action succeeds against every path. The app's own container and the selected target's actual access permissions still matter. The user did not perform any of these write/delete operations during this audit.

### Operations screen findings

`OperationsView.swift` has a path field and a “Grant Access” action. After the grant action reports success, the screen offers export, import, overwrite, move, and delete controls.

Two implementation details deserve attention:

1. The “Move File” handler writes the imported byte data to `URL(fileURLWithPath: path)`; it does not remove or move the original imported file. Its current behavior is therefore a write/copy-to-target operation, despite the label.
2. The “Delete File” button is disabled when `imprtData` is empty, even though deleting the target path does not use `imprtData`. This appears to be an unnecessary UI condition.

The “Overwrite File” and “Move File” handlers both write imported bytes to the entered target path. No operation was invoked during this review.

### WriteHelpers finding

In `WriteHelpers.swift`, `writeFile(_ data: Data, to url: URL)` accepts a destination URL but calls `data.write(to: MGURL.fsGestaltURL)`. The supplied `url` parameter is unused. This appears to be a likely implementation bug: callers may reasonably expect the requested destination to be used, while this helper instead targets the fixed MobileGestalt URL.

This is a static source observation only. Do not call this helper or test it against a real device path; doing so could overwrite device configuration data.

The separate `writeFileTemp` helper does use its `url` argument and performs a temporary-file/replace-or-move flow. The separate `writeFileAtomically` helper opens the requested path with read/write flags and performs truncate/write/verification/rollback logic. These functions demonstrate that the project contains multiple write strategies; they do not prove that the current process has permission to use them on arbitrary targets.

### File helper behavior

`FileHelpers.swift` contains ordinary filesystem operations for reading text/plist data, making a temporary copy for sharing, renaming via move, compressing/extracting, duplicating via read-then-write, and copying bytes to the clipboard. All are subject to actual access checks and may fail. A function existing in the source is not equivalent to a successful sandbox escape or a privilege elevation.

### Security and evidence interpretation

- Erosion's File Browser is more than a path-listing UI: source code includes read, export, create, rename, copy, and delete paths.
- The source shows intended use of the sandbox-extension grant mechanism, but it does not prove that every protected target is readable or writable on the user's iOS build.
- The on-device observations in this report remain metadata/listing observations. No private service database, diagnostic payload, analytics record, or power telemetry content was read.
- No write, overwrite, rename, delete, permission change, root escalation, kernel access, or persistence test was performed.
- The two likely UI/implementation defects above should be reported to Erosion maintainers with file/function references. They should not be validated by running destructive operations on the user's primary iPhone.



## Cross-feature audit: all visible worse_query call sites (2026-12-13)

A repository-wide source search on the current Erosion default branch found direct `wq.grantAccess` call sites in:
- `FileManager/Helpers/InfoHelpers.swift` — per-item container identifier lookup;
- `FileManager/Browser/FileBrowserView.swift` — optional grant before loading a browsed directory;
- `Tweaks/OperationsView.swift` — user-entered target path for the file-operations screen;
- `Tweaks/ConfigView.swift` — configuration profile directory setup;
- `Tweaks/KeypadView.swift` — Dialer/Phone app container access;
- `Tweaks/GestaltView.swift` — MobileGestalt file's containing directory;
- `Tweaks/PosterBoardView.swift` — target directories for wallpaper descriptor installation.

This is a meaningful new finding: `worse_query` is a shared access primitive used by several Erosion features, not only the File Browser. It supports the app's selected customization workflows; it does not imply a general-purpose root shell or unrestricted access to every system path.

### Handle-release coverage

A source search for `wq.releaseHandle` found an explicit Swift call only in `InfoHelpers.swift`. The other listed call sites invoke `grantAccess` without a visible matching `releaseHandle` in the same feature source files.

This raises a handle-lifecycle question, but it is not enough to conclude that the other flows leak handles: the native sandbox extension may be intended to remain active for the app's subsequent filesystem operations, and the lifetime/ownership contract needs confirmation from the exploit implementation and platform behavior. No repeated-grant stress test was performed. The earlier confirmed early-return issue in `getBIDFromXattr` remains a separate source-level concern.

### Feature-specific behavior and safety notes

- `ConfigView.swift` uses the grant to access configuration profile files and exposes supervision-related settings. Its own warning says not to use the tweak on an already MDM-configured device. Do not test or alter supervision/MDM settings on the user's device.
- `KeypadView.swift` requests access to the Phone app container and delegates keypad changes to `KeypadManager`. This is an app-customization workflow, not evidence of access to arbitrary app data.
- `GestaltView.swift` requests access to the MobileGestalt file's parent directory and then writes the generated data through `mgWrite`. The previously documented `writeFile` destination-argument issue is especially relevant to this call chain; do not invoke or test it against the real device.
- `PosterBoardView.swift` requests access to selected PosterBoard target directories and copies imported descriptor files into those locations. The feature also contains reset paths that remove directory contents; do not use reset/delete actions as exploit tests.
- `OperationsView.swift` accepts arbitrary path text and exposes overwrite/delete actions after a grant. Keep this screen out of any destructive testing.

### Updated conclusion

The new cross-feature map shows Erosion uses its sandbox-extension primitive to enable several narrowly scoped customization features (configuration, keypad, MobileGestalt, PosterBoard) as well as file browsing. This is stronger evidence of the exploit's intended practical role than path enumeration alone, but it still does not demonstrate root, kernel read/write, or unrestricted access. The next useful research step is to audit the native token ownership/lifetime contract and the individual feature managers statically, not to try protected paths or destructive operations on the iPhone.


## Feature-manager audit: Keypad, MobileGestalt and PosterBoard (2026-12-14)

### Confirmed Keypad data-loss risks (static source review)

Reviewed `Erosion/Handlers/Tweaks/KeypadManager.swift`.

1. `applyKeypadItems()` iterates all 12 keypad items and writes each item's `imgData` to every filename variant returned for that key. There is no guard that skips an item whose `imgData` is empty. Since the manager initializes the array with empty `Data()`, an incomplete or not-yet-loaded keypad state can cause empty data to be written over existing Phone keypad image files. This is a credible data-loss risk in the implementation.
2. `resetKeypadItems()` enumerates the entire `Library/Caches/TelephonyUI-10` directory and calls `removeItem` on every entry. It does not restrict deletion to files created by Erosion or to a known allowlist of keypad image filenames. This could delete unrelated contents in that directory.
3. `applyKeypadItems()` writes all six filename variants per key, rather than only the current appearance or a subset explicitly selected by the user. This broadens the write footprint.

These are source-level findings, not device-tested outcomes. Do not invoke Apply or Reset on the user's iPhone as a test. Recommended maintainer fixes: preserve originals, refuse to write empty image data, validate target paths, maintain an explicit list of files created/modified by Erosion, and restrict reset to that allowlist with a confirmation/backup step.

### MobileGestalt write-path finding

`GestaltStore.swift` identifies the target as the shared SystemGroup MobileGestalt cache. `GestaltHelpers.swift` selects between three write implementations. The previously documented `writeFile(data,to:)` implementation ignores its URL parameter and writes to the fixed MobileGestalt URL, which happens to match the current caller's intended target but makes the helper unsafe for reuse. The alternate atomic writer and temporary-file writer are separate paths. No write path was executed.

The MobileGestalt feature modifies cache data and contains explicit warnings in its UI about instability, feature breakage, and possible soft-bricking. In particular, its iPadOS-related mutation edits a fixed byte range in the serialized cache after pattern checks. This is a brittle format-dependent transformation, not a general capability to modify arbitrary system files. Do not enable these tweaks on the user's iPhone as an experiment.

### PosterBoard import/apply behavior

`PBHandler.swift` extracts imported theme archives into temporary storage, identifies descriptor directories, copies descriptors into Erosion's own app-managed import folder, and for some target types rewrites identifier values in descriptor metadata. `PosterBoardView.swift` later requests access to the selected PosterBoard destination and copies descriptor folders/files into that destination.

This confirms a specific, feature-scoped write workflow: Erosion can stage user-imported wallpaper descriptors and attempt to install them into selected PosterBoard locations after obtaining access. It does not establish arbitrary write access. The same view also exposes reset operations that remove contents of target descriptor directories; do not use those operations for testing.

### Updated practical conclusion

The strongest new result is not evidence of a broader jailbreak. It is a concrete implementation safety issue in the Keypad manager: its apply/reset operations are broader than their apparent purpose and can risk damaging existing Phone keypad assets. This should be treated as a maintainer-level bug and not reproduced on the user's device. The MobileGestalt and PosterBoard audits further clarify that Erosion's write behavior is tied to specific customization targets and carries real stability/data-loss risks.


## Native worse_query follow-up: three additional cleanup/resource findings (2026-12-14)

Reviewed the current Erosion files `Erosion/Exploits/worse_query.m` and `Erosion/Exploits/WorseQuerySwift.swift`. These are static source findings only; no failure injection, repeated-call stress test, or device modification was performed.

1. **App Group Caches restoration is skipped on symlink-creation failure.** The function removes the app group's `Library/Caches` entry before creating the temporary symlink. If symlink creation fails, it closes the dynamic library and returns `-4`, but does not call `clean_symlink(group)`. The cleanup helper is the code that removes the temporary link and recreates the Caches directory. This is a credible app-data integrity risk on that error path.
2. **Container query object is not freed on that same failure path.** A query is created before the symlink operation. The `-4` branch returns without calling `query_free(query)`. This can leak a Container Manager query object when that branch is reached.
3. **The XPC identifier object has no visible release.** The code creates `identifier` with `xpc_string_create(group.UTF8String)` and passes it to `query_set_group_identifiers`, but the reviewed function contains no corresponding `xpc_release(identifier)`. Depending on the ownership contract of the Container Manager setter, this may be an XPC object lifetime leak. Confirm the setter's ownership semantics with maintainers before treating it as a definite leak.

These findings are implementation/resource-management defects, not three demonstrated security vulnerabilities and not a new sandbox escape. The first two share one error branch; the third depends on the XPC API ownership contract. Do not intentionally trigger the `-4` branch or stress-test calls on the user's primary iPhone. Recommended maintainer review: use a single cleanup path for all exits after query creation, restore the App Group Caches directory on every failure, free the query consistently, and document/implement XPC object ownership explicitly.

Source references:
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Exploits/worse_query.m
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Exploits/WorseQuerySwift.swift


## Ownership cross-check: XPC object lifetime finding strengthened (2026-12-14)

The earlier observation that `worse_query.m` does not visibly release the `identifier` XPC object is now supported by an API ownership cross-check:

- Apple documents that XPC objects created with a create function start with a retain count of 1 and that the caller is responsible for calling `xpc_release` when the object is no longer needed: https://developer.apple.com/documentation/xpc/xpc_object_t
- Apple's `xpc_release` documentation reiterates that creators must balance the reference they obtain: https://developer.apple.com/documentation/xpc/xpc_release
- The earlier public `forcequitOS/bad_query` implementation explicitly calls `xpc_release(identifier)` on its error and success cleanup paths after passing the identifier to `query_set_group_identifiers`: https://github.com/forcequitOS/bad_query/blob/main/bad_query/bad_query.c

In the current Erosion `worse_query.m`, `identifier = xpc_string_create(group.UTF8String)` is followed by `query_set_group_identifiers(query, identifier)`, but no `xpc_release(identifier)` appears on the success path or any subsequent error path. This makes an XPC object lifetime leak a strong source-level finding, subject only to confirming that no undocumented ownership transfer occurs in the private Container Manager setter. The older implementation's explicit release is supporting precedent, not a formal contract for that private setter.

The three concrete resource/integrity issues currently supported by source review are therefore:
1. Missing App Group Caches restoration and missing `query_free(query)` on the symlink-creation failure branch.
2. Missing release of the XPC identifier object created by `xpc_string_create`.
3. Missing sandbox-extension handle release in `getBIDFromXattr` when `getxattr` fails after a positive handle is obtained.

These are cleanup/resource-management defects. They are not three demonstrated privilege-escalation vulnerabilities or three new exploits. No fault injection, resource-exhaustion test, or protected-file access test was performed.


## File Browser access-lifetime finding: missing xattr leaves sandbox handle unreleased (2026-12-14)

A follow-up static trace connected the previously identified getBIDFromXattr early-return issue to actual File Browser content reads.

### Source path

1. FileItemHelpers.swift calls getBIDFromXattr(item.fileURL) while constructing each FileItem.
2. InfoHelpers.swift / getBIDFromXattr calls wq.grantAccess(path: url.path). When the returned handle is positive, it calls getxattr for com.apple.containermanager.identifier.
3. If getxattr returns a negative result, the helper returns nil immediately. In particular, its own comment identifies errno 93 as “attribute not found”. The wq.releaseHandle(handle) call is located after this early-return branch, so it is skipped when the attribute is absent.
4. FileRow.swift runs conformsToTextViewer(file.fileURL) and conformsToPlistViewer(file.fileURL) from onAppear. Those helpers attempt to read the file contents using String(contentsOf:encoding:) and Data(contentsOf:).

### Finding and impact

This is stronger evidence for the practical consequence of the handle-lifecycle defect: when a file lacks the queried extended attribute (the code explicitly handles “attribute not found”), Erosion can leave the sandbox-extension handle unreleased, while the File Browser proceeds to perform content-read checks on that same file path.

The likely issue is **overlong sandbox-extension lifetime / capability retention**. The access is still obtained through Erosion's intended worse_query mechanism and for a path the app is actively enumerating; this does not demonstrate a new sandbox escape, privilege escalation, root, or access beyond the granted target. It may, however, leave access active longer than intended and accumulate handles across many enumerated files.

### Confidence and limitations

- High confidence in the control-flow defect: the early return precedes the only visible release call.
- The code explicitly treats errno 93 (“attribute not found”) as a normal non-fatal condition, making this path plausible for files without the container identifier xattr.
- The File Browser's content-read checks are visible in source, but this audit did not measure the actual sandbox extension lifetime or prove that a later read succeeds solely because of the leaked handle.
- No repeated-grant stress test, protected-file read, or device-side fault injection was performed.

### Recommended maintainer fix

Use a guaranteed cleanup mechanism (defer or a single cleanup path) immediately after obtaining a positive handle, so every exit releases it. If later file operations intentionally need the extension, transfer ownership explicitly to a scoped object and release it after those operations finish. Do not retain handles implicitly as a side effect of metadata lookup.

Source references:
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/FileManager/Helpers/InfoHelpers.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/FileManager/Helpers/FileItemHelpers.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/FileManager/Browser/FileRow.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/FileManager/Helpers/FileHelpers.swift


## Cross-feature sandbox-extension ownership audit (2026-12-14)

A further static review checked the successful `wq.grantAccess(path:)` call sites in the configuration, Keypad, MobileGestalt, and PosterBoard features against the API's return tuple and the available release method.

### Source observations

- `WorseQuerySwift.swift` defines the return type as `(Bool, Int64, String)`. On success, the second value is the positive handle returned by native `worse_query`; `releaseHandle(_:) ` forwards that handle to `worse_query_release`.
- `ConfigView.doSetup()` stores the tuple in `res` and checks `res.0`, but does not use `res.1` or call `releaseHandle`.
- `KeypadView.onAppear` discards the entire result with `let _ = wq.grantAccess(path: mpContainerPath)`.
- `GestaltView.onAppear` checks only `res.0` after requesting access to the MobileGestalt cache directory; the returned handle is not stored or released.
- `PosterBoardView.applyObjects()` checks only `res.0` for each distinct descriptor target. The positive handles are not stored or released before the function continues to copy descriptors.

### Finding: successful feature grants have no visible release owner

These call sites obtain access through an API that returns an explicit handle and exposes a matching release method, but the feature code does not retain the handle or call the release method. This is a credible resource-lifecycle defect: Erosion has no visible feature-scoped owner capable of explicitly ending those grants after the associated read/write operation completes.

The strongest directly supported statement is **missing explicit handle release in these feature call paths**. Whether this causes a practically measurable extension-retention window, how long the extension remains active, and whether the OS automatically cleans it up at process termination were not established in this static audit. Do not describe this as a new sandbox escape or proof of cross-app access. It may be intentional for the lifetime of the app, but that ownership policy is not documented in these call sites.

### Recommended maintainer change

Capture the returned handle on success and give it an explicit owner whose lifetime matches the feature operation. Release it on every success and failure exit after the final filesystem operation (for example, with a scoped cleanup/defer pattern). If the extension is intentionally retained for the whole feature/session, document that policy and keep the handles in a managed collection that is released when the feature closes or the app shuts down.

### Scope and safety

This is source-only evidence. No repeated-grant stress test, forced failure, protected-file read, or device-side write/reset operation was performed. The user's iPhone was not modified.

Files reviewed:
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Exploits/WorseQuerySwift.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Tweaks/ConfigView.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Tweaks/KeypadView.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Tweaks/GestaltView.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Tweaks/PosterBoardView.swift


## Archive extraction path-confinement review (2026-12-14)

Reviewed `Erosion/Libraries/CompressionWrapper/Compression.swift` and the call sites in File Browser, Keypad theme import, and PosterBoard theme import. Static source review only; no crafted archive was created or extracted.

### Source-level observation

The `Compression.extract(path:to:options:)` implementation:
- creates a libarchive disk writer;
- uses the caller's `options.rawValue` directly in `archive_write_disk_set_options`;
- defaults to `restoreTime`, `restorePermissions`, `restoreACLs`, and `restoreFFLags`;
- does not include the wrapper's available `secureNoDotDot` option (`ARCHIVE_EXTRACT_SECURE_NODOTDOT`) in its default options;
- does not include the wrapper's available `rejectAbsolutePaths` option (`ARCHIVE_EXTRACT_SECURE_NOABSOLUTEPATHS`);
- takes each archive entry pathname and combines it with the requested destination before passing it to the disk writer.

The wrapper exposes both security flags, but the default extraction configuration does not enable them.

### Potential finding: archive extraction is not explicitly confined to its destination

Without the secure path flags, archive entry names containing parent-directory components or absolute path forms may not be constrained to the intended extraction root by this wrapper. This is a credible archive path-traversal / Zip Slip risk and warrants maintainer review. The actual behavior also depends on the linked libarchive version and its path handling, so this source review alone does not establish a successful escape or overwrite.

### Affected call paths

- File Browser: `unzipFile(_ url:)` extracts an archive into the archive's parent directory.
- Keypad theme import: `KeypadManager.importTheme(fromURL:)` extracts user-selected theme archives into temporary storage.
- PosterBoard theme import: `PBHandler.makeObjectFromTendies(at:)` extracts user-selected `.tendies` archives into a temporary directory.

The import paths are user-selected local files. The impact depends on the write permissions available to Erosion in each call context. This is not evidence of escaping the iOS app sandbox, gaining root, or reading another app's protected data.

### Recommended maintainer fix

- Enable `ARCHIVE_EXTRACT_SECURE_NODOTDOT` and `ARCHIVE_EXTRACT_SECURE_NOABSOLUTEPATHS` by default for untrusted archives.
- Canonicalize and verify every resolved output path remains inside the intended extraction root before writing.
- Consider avoiding restoration of ACLs and file flags for untrusted imports unless required.
- Add regression tests using harmless archive entries that normalize outside the destination, and assert extraction rejects them. Do not use device-protected targets for tests.

### Confidence and limitations

High confidence that the wrapper's defaults omit the two explicit libarchive path-confinement flags. The exploitability and exact write impact remain unverified; no crafted archive, extraction test, or device-side write was performed.

Source:
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Libraries/CompressionWrapper/Compression.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/FileManager/Helpers/FileHelpers.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Handlers/Tweaks/KeypadManager.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Handlers/Tweaks/PBHandler.swift


### Additional confirmation from Erosion's vendored libarchive header

The repository's own `Erosion/Libraries/libarchive/archive.h` documents the defaults explicitly:
- `ARCHIVE_EXTRACT_SECURE_NODOTDOT`: default is to **not reject** entries containing `..` path elements.
- `ARCHIVE_EXTRACT_SECURE_NOABSOLUTEPATHS`: default is to **not reject** absolute paths.
- `ARCHIVE_EXTRACT_SECURE_SYMLINKS`: default is to **not guard** against extraction redirected through symlinks.

The wrapper's default option set omits all three flags. This strengthens the source-level concern: the extraction wrapper does not opt into libarchive's explicit protections against parent-directory traversal, absolute paths, or symlink-redirection. It still does not prove a successful write outside the destination on the actual iOS build; that requires a controlled regression test in an isolated disposable environment and confirmation of the exact linked libarchive behavior.


## Automated archive-extraction source regression checks (2026-12-14)

Added a GitHub Actions workflow and Python unittest suite in the audit repository:

- `tests/test_erosion_archive_defaults.py`
- `.github/workflows/archive-audit.yml`

The workflow checks out the audit repository, fetches the current upstream Erosion source, and inspects the `Compression.extract()` default option set. It asserts that the defaults include all three path-confinement flags:

- `.secureNoDotDot`
- `.rejectAbsolutePaths`
- `.secureSymlinks`

It also verifies that the wrapper passes the selected option bitmask to `archive_write_disk_set_options` and that the vendored header declares a libarchive version.

**Important interpretation:** these are static source-regression checks, not a runtime archive extraction test. They do not create or extract a traversal archive, do not demonstrate an actual write outside the destination, and do not test Erosion's compiled iOS binary. Based on the source currently reviewed, the three default-flag assertions are expected to fail until the upstream defaults are hardened. A passing run after a source change would show only that the expected flags are present in the default configuration; runtime behavior still requires a separate disposable test harness using the exact vendored libarchive build.

The workflow was committed to the audit branch. A workflow run has not yet been observed, so no CI pass/fail result is claimed.


## Archive extraction: linked library clarification and import-path impact (2026-12-14)

A follow-up review of `Erosion.xcodeproj/project.pbxproj` changes an important qualification in the earlier archive assessment.

### Which libarchive is linked

The Xcode project explicitly adds `libarchive.tbd` to the Erosion target's Frameworks build phase. Its file reference points to:

`Platforms/iPhoneOS.platform/Developer/SDKs/iPhoneOS26.2.sdk/usr/lib/libarchive.tbd`

Therefore, the app target links the libarchive library provided by the iOS SDK/OS, rather than building a libarchive implementation from the repository's vendored header tree. The vendored `archive.h` identifies itself as 3.6.2dev, but that header version must **not** be reported as the confirmed runtime library version. The exact libarchive implementation/version present on the tested iOS 27.0 device has not been established. This makes runtime validation of the missing flags even more important.

### Expanded default-option observation

The wrapper's default option set omits all three relevant protections exposed by its own `ArchiveOptions` type:
- `secureNoDotDot` / `ARCHIVE_EXTRACT_SECURE_NODOTDOT`;
- `rejectAbsolutePaths` / `ARCHIVE_EXTRACT_SECURE_NOABSOLUTEPATHS`;
- `secureSymlinks` / `ARCHIVE_EXTRACT_SECURE_SYMLINKS`.

The vendored header documents these as opt-in protections, but because the linked implementation comes from the iOS SDK, the header is evidence of the intended flag definitions, not proof of the runtime implementation's exact behavior.

### Import-path review

- Keypad theme import creates a uniquely named directory under `URL.temporaryDirectory`, extracts the user-selected archive there, and then enumerates files beneath that directory. The code subsequently reads matching image files into app memory.
- PosterBoard `.tendies` import likewise extracts to a uniquely named temporary directory, enumerates expected descriptor folders, and moves selected descriptors into the app's own PosterBoard storage.
- File Browser extraction targets the archive's parent directory.

These call paths show that extraction results are subsequently consumed by application logic. They do not prove that a traversal entry can escape the extraction root on the actual iOS-linked libarchive, nor that it can write outside Erosion's app container or beyond any granted sandbox extension. No archive was extracted during this review.

### Updated conclusion

The source-level configuration issue remains valid: the wrapper does not request the three path-confinement protections by default. However, the precise runtime outcome is unresolved because Erosion links the SDK-provided libarchive and the tested device's linked library version/behavior has not been verified. Treat this as a **high-priority hardening issue requiring a safe isolated runtime test**, not as a confirmed Zip Slip exploit or sandbox escape.

Recommended fix remains to enable the three secure extraction flags by default for untrusted archives and validate canonical output paths against the intended extraction root before writing. Regression tests should run against the actual linked implementation where possible, using only a disposable test directory.


### Automated check for the Xcode linkage (follow-up)

The audit test suite now also checks the Xcode project file for the explicit `libarchive.tbd` reference and its `iPhoneOS26.2.sdk/usr/lib` SDK path. This is a static build-configuration check only. It confirms the project references the SDK stub; it does not identify the concrete dylib version loaded by iOS 27.0 at runtime.

The archive workflow's red result is intentional at this stage: the three hardening assertions fail because the current Swift wrapper default list omits the corresponding options. A red result is a finding signal, not proof that an archive can escape its extraction directory. The Xcode-linkage assertion is a separate check and can pass while the hardening assertions fail.


### CI result for the expanded static audit (run #2)

GitHub Actions run `49297174422` completed the archive audit against upstream Erosion commit `fa6fa1c1260d93f308baf946b083cfe7e2d80109`.

Result: 6 tests ran; 3 passed and 3 failed.
- Passed: the wrapper forwards selected flags to libarchive.
- Passed: the project references the SDK-provided `libarchive.tbd` at the iPhoneOS 26.2 SDK path.
- Passed: the vendored header contains an `ARCHIVE_VERSION_NUMBER` declaration.
- Failed: default options omit `.secureNoDotDot`.
- Failed: default options omit `.rejectAbsolutePaths`.
- Failed: default options omit `.secureSymlinks`.

This is a successful reproduction of the **source configuration gap**. It is not a runtime exploit test.

### PosterBoard post-extraction handling

The additional call-site trace shows that after extraction into a uniquely named temporary directory, PosterBoard enumerates descriptor folders, creates a new app-owned import folder under `AppURL.pbFolders`, and moves selected descriptor directories there. For non-Mercury targets it then rewrites selected descriptor identifiers. This demonstrates that extracted content is subsequently consumed and moved into Erosion's own app-managed storage. It still does not establish that a traversal entry can escape the temporary extraction root: that depends on the runtime libarchive path handling and filesystem behavior, neither of which has been tested.

The File Browser's `unzipFile` helper extracts to the archive's parent directory, so its intended extraction root is the directory containing the selected archive. Keypad and PosterBoard imports use temporary directories. The affected call paths therefore have different potential impact scopes and must not be collapsed into one claim.

## Temporary extraction-directory cleanup review (2026-12-14)

A read-only source trace of the two theme-import call paths found a separate cleanup concern:

- `KeypadManager.importTheme(fromURL:)` creates a uniquely named directory under `URL.temporaryDirectory`, extracts the selected theme archive there, reads matching image files into app memory, and returns. There is no visible `defer` or `removeItem(at:)` cleanup for that extraction directory on either the success or error path.
- `PBHandler.makeObjectFromTendies(at:)` similarly creates a unique `ImportedTendies_...` directory under the temporary directory and extracts the selected archive there. It moves selected descriptor folders into Erosion's own PosterBoard storage, but there is no visible removal of the temporary extraction root on success or failure.

### Interpretation

This is a source-level temporary-file hygiene issue: imported archive contents and leftover directory structures may remain in the app's temporary storage longer than needed, consuming space and potentially retaining user-imported content. The OS may purge temporary files at its discretion, so persistence duration is not established. This is not a sandbox escape, privilege escalation, or proof of access to data outside Erosion's container.

### Recommended maintainer change

Use a scoped cleanup strategy for each unique extraction directory (for example, a cleanup owner with `defer`) and ensure cleanup occurs after all selected files have been copied/moved and consumed. Preserve only the intended imported assets in the app's managed storage. Add tests that verify temporary extraction roots are removed after both successful and failed imports.

No archive was imported and no files were created or deleted on the user's iPhone during this review.

Sources:
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Handlers/Tweaks/KeypadManager.swift
- https://github.com/jailbreakdotparty/Erosion/blob/main/Erosion/Handlers/Tweaks/PBHandler.swift


## User-observed Dialer theme import attempt — 2026-12-14

The user selected the previously prepared benign ZIP test archive through Erosion 1.0 (Release) > Tweaks > Dialer Themer > Import on the reported iPhone13,2 / iOS 27.0 device. Erosion displayed its generic “Failed to import file!” alert. The subsequent Home log included:

```text
(kp) failed to import theme: The operation couldn’t be completed. (Swift.String error 1.)
(kp) failed to import theme: The operation couldn’t be completed. (Swift.String error 1.)
```

The same log also showed repeated `wq` failures for `/` with result `-6`, and a failed access message for `/var/containers/Data/System` with result `851`. These messages do not establish root or successful access to those paths.

### Source correlation

In `KeypadManager.importTheme(fromURL:)`, Erosion creates a unique directory under `URL.temporaryDirectory`, calls `Compression.shared.extract(path:to:)`, enumerates the extracted directory, and then validates the expected Dialer theme folder/files. The function can throw Swift String errors when no files are found, no expected TelephonyUI folder is present, or no supported key images are matched. The outer `KeypadView.handleImport` also logs an error after the helper returns false. Therefore two identical `(kp)` lines can represent one failed import reported at two layers, not necessarily two separate import attempts.

### Interpretation and limits

- The archive was selected through the Dialer theme importer, but Erosion rejected it as an invalid/incompatible theme.
- The generic `Swift.String error 1` text does not identify which validation condition failed. The log alone does not establish whether extraction completed successfully or whether a traversal marker was written.
- This was not a valid runtime path-traversal test result. No marker location was inspected, no file outside the temporary extraction directory was confirmed, and no protected path was targeted.
- Do not repeat this archive through Dialer Themer. A meaningful runtime test requires a purpose-built disposable harness or an importer that exposes a safe, known extraction directory and a verifiable marker location.
- The user reported no theme application or intentional modification of system files. No device damage is indicated by the supplied log.

This observation is user-supplied and has not been independently reproduced. It does not confirm Zip Slip, sandbox escape, privilege escalation, root, or jailbreak.


### Follow-up interpretation of the supplied test ZIP and importer control flow

The test ZIP prepared for this attempt contains one ordinary top-level directory, `inside/`, with a harmless marker file, plus a separate `../EROSION-AUDIT-TRAVERSAL-MARKER.txt` entry. In the current Keypad importer source, after extraction, if the extraction root contains exactly one visible entry, the importer descends into that entry and scans it for recognized Dialer key image names. Since `inside/SAFE-MARKER.txt` is not a recognized Dialer key image, the source would then throw its explicit “the file was unzipped, but no keys were found?” string error. This is a plausible explanation for the observed generic `Swift.String error 1` and is consistent with the importer having progressed beyond archive extraction into theme validation.

This control-flow correlation is stronger than treating the error as proof extraction failed, but it still does not prove that libarchive wrote the `../` marker. The app log does not report the marker path, and the temporary extraction directory was not inspected. The result remains inconclusive for traversal. No further attempt should use the Dialer importer unless the marker can be safely verified in the app's temporary container.


### CI status for the follow-up audit commit

GitHub Actions run `49302169700` for commit `badb4ad61f6f526bda283dccde71d993c7da18fb` completed successfully. Its `source-audit` job completed the step “Run archived-source audit checks” with conclusion `success`. This is a source-audit workflow result only; it is not a device-side archive extraction test and does not change the inconclusive runtime traversal status above.


## On-device archive path-traversal observation — 2026-12-14

The user subsequently located the exact temporary extraction directory created by the Dialer theme import attempt using Erosion File Browser > Favorites > Temp. The directory name ended in `_EROSIONTMP`.

The user reported that the extraction directory contained:

```text
<archive>_EROSIONTMP/
└── inside/
    └── SAFE-MARKER.txt
```

The user opened `SAFE-MARKER.txt`; its contents were:

```text
Erosion audit: normal in-folder extraction marker
```

The user then navigated one level above the `_EROSIONTMP` extraction root, still within the Erosion app's temporary directory, and found:

```text
EROSION-AUDIT-TRAVERSAL-MARKER.txt
```

The user opened that file and reported its contents as:

```text
Erosion audit: harmless parent-directory marker. No system path targeted.
```

### Result and interpretation

This is user-observed runtime evidence that the archive entry using a parent-directory component (`../EROSION-AUDIT-TRAVERSAL-MARKER.txt`) was materialized in the parent of the dedicated `_EROSIONTMP` extraction directory, while the ordinary in-folder marker was also extracted beneath `inside/`.

Accordingly, the test demonstrates a path-confinement failure relative to the intended extraction root: an archive entry escaped that root and wrote a harmless file into its parent directory. This is a confirmed Zip Slip-style path traversal **within the app's temporary storage area** for this specific import and device configuration, based on the user's direct File Browser observation.

The result does **not** demonstrate escape from Erosion's iOS app container/sandbox, access to another app's private data, a write to a system-protected location, root, kernel compromise, persistence, or a jailbreak. The marker text explicitly records that no system path was targeted. The exact linked libarchive runtime version remains unverified. The observation establishes the resulting file location for this test, not the full range of paths that may be affected.

### Recommended remediation

- Treat archive entry paths as untrusted.
- Enable the secure extraction options for parent-directory traversal, absolute paths, and symlink redirection by default.
- Canonicalize each destination path and verify it remains within the intended extraction root before writing.
- Add a regression test that asserts a harmless `../` entry is rejected and no file appears in the extraction root's parent.
- Clean up the temporary extraction directory and any test marker after evidence is preserved, using the app's normal safe file-management path. Do not test against system or other-app locations.

### Scope

The user did not report modifying or deleting any system file. No further traversal attempt or protected-path test is warranted on the primary phone. Preserve this as a narrowly scoped, device-observed archive path-confinement defect, not as a sandbox escape or jailbreak finding.
