# iPhone 12 / iOS 27.0 beta 1 — research status

**Scope is fixed:** iPhone 12, product identifier `iPhone13,2`, board `d53gap`, iOS 27.0 Developer Beta 1, build `24A5355q`. Later betas are not candidate targets; they may only be used as patch-boundary controls.

## Executive status

**A reproducible, target-specific static-analysis baseline exists. No vulnerability, exploit primitive, exploit chain, or jailbreak has been demonstrated.**

| Area | Evidence | Status |
|---|---|---|
| Target identity | Device/build reported by on-device diagnostics | Confirmed |
| Research kernel provenance | Kernelcache SHA-384 matches target BuildManifest digest | Confirmed |
| Kernel extraction | LZFSE decode output exactly 65,880,064 bytes, matching declared size | Confirmed |
| Kernel container | ARM64e Mach-O fileset, SHA-256 recorded | Confirmed |
| AppleAVE2 presence | Fileset entry and embedded ARM64e kext Mach-O located | Confirmed |
| AppleAVE2 structure | Segments, sections, UUID and function-start metadata parsed | Confirmed |
| AppleAVE2 vulnerable condition | No matching vulnerable code path or guard established | Unknown |
| copyfile smoke test | Normal app-owned file operations pass inside app sandbox | Confirmed; not a vulnerability test |
| Jailbreak | No exploit or privilege escalation demonstrated | Not achieved |

## Verified AppleAVE2 facts

The exact target Research kernelcache contains `com.apple.driver.AppleAVE2` at fileset file offset `2527088`, VM address `0xfffffff00726cf70`.

Embedded Mach-O:
- ARM64e, `MH_KEXT_BUNDLE`
- UUID: `e2bf715c38423291aa402075dabf2d95`
- 10 load commands; declared command bytes and parsed bytes both 1,800.
- `__TEXT_EXEC`: VM `0xfffffff008348820`, file offset 20,203,552, size 1,862,224.
- `__DATA_CONST`: VM `0xfffffff007cbbec0`, file offset 13,336,256, size 75,304.
- `__TEXT_EXEC.__text`: size 1,862,224.
- `__DATA_CONST.__const`: 45,040 bytes.
- `__DATA_CONST.__kalloc_type`: 21,248 bytes.
- `__DATA_CONST.__kalloc_var`: 7,680 bytes.
- `LC_FUNCTION_STARTS` decodes to 2,994 function-start addresses. The first is `0xfffffff008348820`, at the start of `__TEXT_EXEC`.
- Ordinary `LC_SYMTAB` has `nsyms=0`; function names are not recovered.

The `__kalloc_type` and `__kalloc_var` data show regular, repeated binary fields. Candidate record strides of 64 and 96 bytes divide the section sizes, but this alone does not prove record layout or field semantics. Values such as `0x2b559a` and `0x2b55b3` have **not** been validated as offsets to strings in the AppleAVE2 image: testing them as offsets relative to the kext start produced binary data, not readable names. Do not label these values pointers, names, or vulnerability indicators without authoritative structure decoding.

## Vulnerability candidate register

| Candidate | Publicly described issue | Target-specific assessment |
|---|---|---|
| CVE-2026-84607 — AVEVideoEncoder | Race condition; advisory says a sandboxed app could execute code with kernel privileges; fixed by improved state management | Highest-priority lead because AppleAVE2 is present, but vulnerable condition and fix mapping are not proven for iPhone13,2 / 24A5355q |
| CVE-2026-86876 — CoreMedia | Sandbox restriction bypass; bounds-checking fix | Candidate only; exact target component/function mapping unknown |
| CVE-2026-84523 — APFS | Out-of-bounds write with possible kernel-memory impact | Candidate only; exact target binary and affected beta status unknown |
| CVE-2026-84624 — CoreML | Restricted-file access due to permissions/path validation | Candidate only; no target-specific validation |
| CVE-2026-86966 — copyfile | Symlink/path handling issue | Public source contains a destination-symlink guard, but exact beta-1 binary patch state is unknown; app smoke test did not exercise the guard |
| CVE-2026-84609 — Software Update | Permissions/path validation issue | Attribution and beta-1 status unknown |
| CVE-2026-65363 — Security | Sandbox escape; improved checks | Attribution and beta-1 status unknown |
| CVE-2026-86916 / CVE-2026-43689 / CVE-2026-84507 | Kernel advisories | Exact component/function/build mapping not established |

“Candidate” means a research lead from public advisory material, not proof that the exact target build is vulnerable. Apple’s affected-device list and broad version ranges do not establish status for a prerelease beta build.

## AVE third-party report limitations

The public report at https://github.com/Ping-2o/ios.CVE-2026-84616-84607/blob/main/REPORT_AVE_84607.md labels itself AI-generated and not human-reviewed. Its analysed device is `iPhone17,5`, not this project's `iPhone13,2`. It infers a possible CVE-2026-84607 fix window, but Apple does not publish a per-CVE code mapping. Its offsets and binary conclusions cannot be transferred to this iPhone 12. Treat it as a lead only.

A model-matched iPhone13,2 beta-1-to-beta-2 delta OTA was inventoried by ZIP central-directory byte ranges. Its AppleVideoEncoder entry is under `payloadv2/patches`, not a standalone full executable. Its presence does not establish the resulting binary or a semantic fix. Beta 2 is a patch-boundary control only, not a target build.

## Stable baseline artifacts

- Research kernelcache file: `kernelcache.research.iphone13`
- Decompressed fileset: `kernelcache.research.iphone13.dec`
- Decompressed fileset SHA-256: `8f051fc3fa1899b8588a885ea8a00332dd1ede14b90cadf2c1a50e6247feabb3`
- Kernelcache manifest SHA-384: `154c74b5c3158b285b68c56b69f45f76467ce11f35c17c77954b8af1cff0842ab015452b8da237d3f683f8804d51c604`
- AppleAVE2 Mach-O UUID: `e2bf715c38423291aa402075dabf2d95`

## Next evidence gates

1. Preserve exact offsets, hashes, command output and source provenance for every new observation.
2. Decode AppleAVE2 metadata using authoritative structure definitions; do not infer pointer meaning from numeric appearance.
3. Identify the relevant AppleAVE2/AVEVideoEncoder state-management code path through reliable symbols, source correspondence or independently validated binary metadata.
4. Keep CVE status “unknown” until the vulnerable condition or a relevant fix is tied to this exact product/build.
5. Keep all validation read-only or confined to the app's own sandbox. Do not access other apps' private containers, escape a sandbox, modify kernel/system state, or deploy persistence.

## Final status

**Stable research baseline: yes. Stable list of confirmed vulnerabilities: no. Working jailbreak: no.** The most concrete current lead is AVEVideoEncoder/CVE-2026-84607, but it remains unconfirmed for this exact iPhone 12 beta-1 build.


## New advisory cross-check — CVE-2026-84607

Apple's own security-content page for iOS 26.7 / iPadOS 26.7 explicitly lists CVE-2026-84607 under **AVEVideoEncoder**, with the impact that a sandboxed app may execute arbitrary code with kernel privileges, and describes the fix as improved state management for a race condition. The same advisory lists availability for **iPhone 11 and later**, which includes the iPhone 12 hardware family. Source: https://support.apple.com/en-us/149041

The iOS 27 security-content page also lists the same CVE under AVEVideoEncoder with the same impact and fix description. Source: https://support.apple.com/en-us/149034

**What this establishes:** the component attribution, impact description, fix class, and supported-device family are directly confirmed by Apple. The iPhone 12 is within the listed hardware family.

**What this does not establish:** whether build `24A5355q` contains the vulnerable race or already includes the relevant state-management fix. Apple’s public advisory does not identify the first fixed prerelease build or map the CVE to a specific binary UUID/function. Therefore the exact beta-1 status remains **unknown**, not confirmed vulnerable.

NVD records CWE-362 (race condition) and lists iOS versions below 27 as affected, with iOS 27 as a fixed release line. This is release-level data and must not be interpreted as a definitive statement about every iOS 27 prerelease build. Source: https://nvd.nist.gov/vuln/detail/cve-2026-84607

### Updated priority

CVE-2026-84607 remains the highest-priority lead because Apple directly attributes it to AVEVideoEncoder and the target device family is included in Apple's supported-device list. The next valid evidence step is a read-only, build-matched comparison of the relevant AVEVideoEncoder/AppleAVE2 components or authoritative symbol/patch metadata. No exploit testing is justified by the advisory alone.


## New third-party AVE report — useful lead, not target proof

A public report titled “REPORT — CVE-2026-84607 (AVEVideoEncoder race → kernel privileges): locating the fix” claims that a per-frame state-consistency guard was added during the iOS 27 beta cycle and that build `24A5355q` was a pre-fix baseline in the report author's analysis. It describes the guard as comparing a client encoder type with a session encoder type and diverting on mismatch.

**Critical scope limitation:** the report's analysed device/build artifacts are for `iPhone17,5`, not this project's `iPhone13,2`. The report is explicitly labelled AI-generated and not human-reviewed. Its offsets, code growth, guard presence/absence, and binary conclusions cannot be transferred to the iPhone 12 kernelcache. Treat its claimed beta-1 pre-fix status as a cross-model research lead only.

This lead raises the priority of a read-only target-matched check, but it does not change this project's CVE status: **unknown for iPhone13,2 / 24A5355q** until the same condition is independently established in this device's AppleAVE2/AVEVideoEncoder artifacts.

Reference: https://github.com/Ping-2o/ios.CVE-2026-84616-84607/blob/main/REPORT_AVE_84607.md


## AppleAVE2 static-string inventory — 2026-12-12

Target remains iPhone13,2 / iOS 27.0 beta 1 / build 24A5355q. The user-provided on-device extraction used the decompressed Research kernelcache and the AppleAVE2 `__TEXT` slice (file offset 2,527,088; size 974,457 bytes).

Confirmed printable identifiers include:
- Client lifecycle names: `AVE_Client_Create`, `Destroy`, `Open`, `Close`, `Init`, `Uninit`, `Prepare`, `Start`, `Stop`, `Process`, `Complete`, `Flush`, `Reset`, `Notify`, `Die`.
- Command-management names: `AVE_Client_CreateCmd`, `DestroyCmd`, `CreateCmdInfo`, `DestroyCmdInfo`, `AppendCmd`, `MoveCmd`, `FinishCmd`, `DupCmd`, `RemoveCmd`, `DispatchCmd`, `HandleCmd`, `HandleAllCmds`, `DropGroupCmds`.
- Parameter-check names: `AVE_UCCmd_CheckParam` and per-command names for Open, Close, Config, Prepare, Start, Stop, Process, Complete, Flush, Reset.
- Subsystem-specific check names include ENC, LRME, MCTF, GGM and DMV.
- Literal validation strings include `AVE_UCCmd_None < selector && selector < AVE_UCCmd_Max`, `selector out of range`, and `failed in dispatchExternalMethod`.
- Buffer-management strings include DPB snapshot/context operations and index-boundary diagnostic messages.

Interpretation limits:
- These are static printable strings and symbol-like identifiers, not a recovered method table, function bodies, or proof of a race condition.
- The strings do not establish selector numeric values, call ordering, lock coverage, object lifetime, or whether any CVE-2026-84607 fix is present.
- The broad kernelcache counts for `externalMethod` and `IOUserClient` include unrelated components and must not be attributed to AppleAVE2.
- No exploit, exploit primitive, race reproduction, or jailbreak has been demonstrated.

Next evidence gate: continue non-invasive static identification of the AppleAVE2 dispatch metadata and relevant binary ranges; any conclusion about CVE-2026-84607 must be tied to the exact iPhone13,2 beta 1 binary rather than another device's report.


## AppleAVE2 load-command verification — 2026-12-12

A further bounds-checked parse of the AppleAVE2 Mach-O header and load commands on the target Research kernelcache identified one `LC_FUNCTION_STARTS` command (`cmd=0x26`):
- Data offset: `65,487,488` (`0x03e70080`)
- Data size: `4,880` bytes
- Range check against the decompressed kernelcache: passed (`dataoff + datasize <= file size`).

This verifies the location and bounds of the function-starts payload only. The payload has **not yet been decoded in this observation**, so no new function count, function address, or symbol-name conclusion is inferred from this command output. The next step is to decode its ULEB128 deltas and independently validate the address base against the kext's segment layout.


## AppleAVE2 function-starts table decoded — 2026-12-12

The on-device ULEB128 decoder processed the 4,880-byte `LC_FUNCTION_STARTS` payload at file offset `65,487,488`:
- Decoded function-start deltas: `2,994`.
- Zero terminator found after `4,879` bytes; one trailing byte remains within the declared payload.
- First decoded delta / cumulative offset: `17,676,464` (`0x10db8b0`).
- First cumulative offset resolves from the AppleAVE2 `__TEXT` VM base `0xfffffff00726cf70` to `0xfffffff008348820`, exactly the start of `__TEXT_EXEC.__text`.
- Last cumulative offset: `19,538,644`. The `__TEXT_EXEC` range ends at cumulative offset `19,538,688` relative to the `__TEXT` base, so the final start lies 44 bytes before that range end.

This independently validates the function-start address base as the kext's `__TEXT` VM address and confirms that the decoded starts span the executable text range. The table gives function boundaries/starts, **not function names**. It does not by itself reveal the external-method dispatch table, lock coverage, object lifetime, or a race condition. The 2,994 count agrees with the earlier inventory, now backed by the user's raw decode output.


## AppleAVE2 function-size inventory and command/synchronization string addresses — 2026-12-12

A second decode of the AppleAVE2 `LC_FUNCTION_STARTS` payload produced 2,994 function-start offsets. Function interval sizes, computed as the distance to the next start (and for the final interval to the end of `__TEXT_EXEC.__text`), have a minimum of 8 bytes, median of 368 bytes, mean of 621.99 bytes, and maximum of 47,708 bytes. These are interval lengths, not verified semantic function sizes; padding, alignment, or non-function regions may affect interpretation.

The 20 largest intervals were observed at offsets relative to the AppleAVE2 `__TEXT` VM base (size, offset):
- 47,708, `0x121b170`
- 36,580, `0x110a654`
- 35,512, `0x1183f38`
- 25,380, `0x1179368`
- 18,376, `0x1128cb0`
- 14,736, `0x10f5e08`
- 12,276, `0x1125cbc`
- 11,740, `0x123d7d4`
- 10,776, `0x11d5920`
- 9,932, `0x1237d38`
- 9,388, `0x11067f8`
- 8,548, `0x11d2508`
- 7,796, `0x11504d4`
- 7,364, `0x1242ee4`
- 7,224, `0x1279d28`
- 6,520, `0x11d0448`
- 5,972, `0x1135510`
- 5,880, `0x11f0e34`
- 5,856, `0x129384c`
- 5,400, `0x114c830`

The following strings were located in the AppleAVE2 `__TEXT` slice (file offsets and VM addresses are string locations, not function addresses):
| String | Slice offset | File offset | VM address |
|---|---:|---:|---:|
| `AVE_Client_DispatchCmd` | `0x64958` | `0x2cd8c8` | `0xfffffff0072d18c8` |
| `AVE_Client_HandleAllCmds` | `0x64a65` | `0x2cd9d5` | `0xfffffff0072d19d5` |
| `AVE_CHM_HandleAllCmds` | `0x5d438` | `0x2c63a8` | `0xfffffff0072ca3a8` |
| `CondWait` | `0x7d13e` | `0x2e60ae` | `0xfffffff0072ea0ae` |
| `CondTimedWait` | `0x7d1c6` | `0x2e6136` | `0xfffffff0072ea136` |
| `LockCache` | `0x80c55` | `0x2e9bc5` | `0xfffffff0072edbc5` |
| `UnlockCache` | `0x80c5f` | `0x2e9bcf` | `0xfffffff0072edbcf` |
| `pClient->eKPIState` | `0x637ec` | `0x2cc75c` | `0xfffffff0072d075c` |
| `pClient->eKPIState` | `0x63926` | `0x2cc896` | `0xfffffff0072d0896` |
| `pClient->eKPIState` | `0x644fe` | `0x2cd46e` | `0xfffffff0072d146e` |
| `AVE_Client_CreateCmd` | `0x6468b` | `0x2cd5fb` | `0xfffffff0072d15fb` |
| `AVE_Client_CreateCmd` | `0x64737` | `0x2cd6a7` | `0xfffffff0072d16a7` |
| `AVE_Client_DestroyCmd` | `0x646e3` | `0x2cd653` | `0xfffffff0072d1653` |
| `AVE_Client_DestroyCmd` | `0x64798` | `0x2cd708` | `0xfffffff0072d1708` |

These string locations narrow the static-analysis targets but do not identify their referencing instructions, containing functions, lock coverage, call order, or a race. A code-reference analysis/disassembly step is still required before drawing conclusions about synchronization or vulnerability status.
