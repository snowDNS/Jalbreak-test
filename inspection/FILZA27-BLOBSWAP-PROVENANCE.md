# Filza-27 / BlobSwap provenance comparison

Date: 2026-12-13

## Scope

This note compares public project descriptions and repository metadata only. It does not validate an IPA, reproduce a sandbox escape, or establish that a specific iOS build is vulnerable.

## What the screenshot claims

The supplied X post describes "Filza-27" as providing file browsing/editing, app-container read/write, App Group access, and media/library browsing on iOS 27.x without root. It attributes the functionality to "hotd0g / blobswap".

The screenshot's IPA URL is truncated, so the exact package, version, signing identity, and source commit cannot be identified from the image alone.

## Public source comparison

1. `rooootdev/blobswap` is a public Swift repository. Its repository description advertises an iOS sandbox escape and its latest commit inspected for this audit is `99d8e2e2f38c52ab5a96fd56082b70538ab7870b` (2026-12-12). The commit is unsigned. This confirms repository provenance and metadata, not runtime behavior on any device.
2. `lostfnm/hotd0g` is a separate public Objective-C research repository. Its description and README identify it as a research write-up. It is not the same repository as BlobSwap.
3. `NightVibes33/Filza-27` is a fork of `0xjohnnydev/FilzaSlop`. Its README describes a jailed/sideloadable file manager and credits FilzaJailedDS, FilzaSlop, MobileHouseArrest-PoC, bad_query, Mond, and other projects. The README inspected here does not list hotd0g or BlobSwap among its upstream credits.
4. The Silzee Filza 27.2.2 listing describes a different build path using `worse_query`, and gives compatibility up to iOS 27.2. That description does not match the screenshot's "hotd0g / blobswap" attribution exactly.

## Assessment

The screenshot's attribution is plausible as a claim about a particular Filza build, but it is not corroborated by the public Filza-27 README inspected here. There are multiple projects/builds using the Filza-27 name and different access backends. We must not treat them as one implementation.

The exact IPA link from the screenshot is truncated. Without the full link or IPA metadata (bundle identifier, version/build, signing identity, and embedded source/build identifiers), we cannot determine which Filza-27 variant the post refers to.

## Safe next verification

- Obtain the complete post link or the exact IPA source URL.
- Verify the publisher and release provenance before installing anything.
- Compare package metadata and declared upstream credits against the corresponding source repository.
- Keep runtime testing to an isolated test device/account and files deliberately created for testing. Do not probe unrelated apps' private data.

## Conclusion

The public evidence supports that BlobSwap and hotd0g are separate research projects, and that at least one public Filza-27 source tree inspected here credits a different set of upstream components. The screenshot alone does not establish that its advertised Filza build is a verified BlobSwap/hotd0g integration, nor that it works on every iOS 27.x build.
