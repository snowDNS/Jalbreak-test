# Bookmark parser static review — format validation and memory-safety boundaries

Date: 2026-12-13  
Repository: snowDNS/Jalbreak-test  
Reviewed source: archived BlobSwap commit 99d8e2e2f38c52ab5a96fd56082b70538ab7870b  
File: blobswap/exploit/bookmark.m

## Scope

This is a source-level review of the archived bookmark parser and its existing regression harness. No private service was invoked, no bookmark was sent to an iOS service, and no attempt was made to obtain sandbox access. The archived source remains unchanged.

## Positive properties confirmed in source

- Output pointers are cleared before parsing begins.
- The parser rejects null inputs and inputs shorter than the minimum header size.
- The header offset is checked against the supplied input length.
- The 32-bit read helper checks that four bytes remain before reading.
- Table count is capped at 8 and entries per table are capped at 256.
- Each table's entry array is checked against the supplied input bounds.
- Nested record lists require a payload length divisible by four.
- Recursive record traversal has a depth limit of 64.
- Dynamic buffer growth checks addition and doubling overflow.
- Memo-table growth checks multiplication overflow.
- Final output size is checked against both 32-bit format limits and size_t addition overflow.
- Failure cleanup frees temporary tables, buffers, memo entries, and partially allocated output.

These are useful parser-hardening properties. They do not prove that every malformed input is rejected or that the parser is free of memory-safety defects.

## Format-validation gaps

### BP-01 — Input-declared total length is not compared with the supplied buffer length

The parser reads the header offset at byte 12 and validates it against source_len. It does not appear to read the input's total-length field at byte 4 and compare that value with source_len.

**Impact:** the parser's acceptance decision is based on the actual supplied buffer length, not on consistency between the format's declared total size and the supplied buffer. This is a format-canonicalization/validation gap; the current evidence does not establish an out-of-bounds access or exploitable memory corruption.

**Recommended patch direction:** when the format specification requires the total-size field to match the serialized object, validate it before following offsets. Define whether trailing bytes are permitted and test both exact-length and trailing-data cases.

### BP-02 — Table record's declared byte length is not checked against its entry count

The table parser reads the table's count and uses the expected fixed layout 20 + count * 12 for bounds validation. The table's own leading length field is not compared with that expected size.

**Impact:** structurally inconsistent table metadata may be accepted if the bytes needed by the parser happen to exist later in the input. This is a parser strictness issue; no memory-corruption result is established.

**Recommended patch direction:** validate the declared table size against the format-defined minimum and count-derived size before reading entries. Explicitly document any permitted extension fields.

### BP-03 — Header alignment is not explicitly validated

The parser checks that the header offset is at least 16 and no greater than the supplied input length. It does not explicitly require the offset to satisfy a four-byte alignment invariant.

**Impact:** whether this is invalid depends on the bookmark format specification. The output builder aligns newly emitted records, but this alone does not establish the required alignment of the input header.

**Recommended patch direction:** confirm the format invariant and reject misaligned offsets if alignment is mandatory. Add a negative regression case only after the invariant is confirmed.

## Existing regression coverage

The C regression suite exercises valid single-table input; the maximum accepted linked-table count and rejection above the limit; missing replacement key; excessive table-entry count; truncated table; empty nested record; misaligned nested-record payload; short header; and header offset outside the input.

The parser workflow compiles the archived implementation with Clang C11, -Wall -Wextra -Werror, AddressSanitizer, and UndefinedBehaviorSanitizer.

The separate mutation harness previously recorded 4,096 deterministic mutation/truncation cases with no failures in its CI run. That result is limited to the tested corpus and does not prove the absence of parser defects.

## Severity and exploitability assessment

| Item | Classification | Current impact evidence |
|---|---|---|
| BP-01 | Format validation gap | No memory corruption demonstrated |
| BP-02 | Format validation gap | No memory corruption demonstrated |
| BP-03 | Specification-dependent validation gap | Alignment requirement not confirmed |
| Bounds/overflow checks listed above | Positive defensive properties | Source-confirmed |

No CVE, remote code execution, sandbox escape, privilege escalation, or jailbreak claim is supported by this review.

## Next safe engineering step

Create malformed-format regression fixtures for declared-length mismatch and table-size mismatch in a separate parser test branch. First establish the format's canonical length semantics from a trusted specification or valid system-generated samples. Keep tests offline and run them under ASan/UBSan. Do not feed mutated bookmarks to private iOS services.