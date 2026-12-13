# iOS security-scoped file diagnostic (safe device probe)

## Purpose
A minimal SwiftUI app to observe the documented security-scoped URL lifecycle for a file the user explicitly selects. It uses the native iOS document picker and public Foundation APIs.

It does **not** call private XPC services, consume sandbox extensions, forge bookmarks, inspect other app containers, or attempt to expand sandbox access.

## Cloud build with GitHub Actions
The workflow is `.github/workflows/ios-scope-probe.yml` on branch `test/ios-owned-files-diagnostics`.

- Every matching push builds the app and uploads an unsigned `.app` ZIP and an unsigned `.ipa` packaged with the standard `Payload/` directory.
- Download `OwnedFilesScopeProbe-unsigned-IPA` from the workflow run and import the extracted IPA into AltStore/AltServer to have it signed with your own Apple ID.
- Optional automatic Apple Development signing is available only if all four signing secrets below are configured; it is not required for AltStore.

Required repository Actions secrets for optional automatic signing:
- `IOS_CERTIFICATE_BASE64`: base64-encoded password-protected Apple Development certificate exported as a `.p12`.
- `IOS_CERTIFICATE_PASSWORD`: password used when exporting that `.p12`.
- `IOS_PROVISIONING_PROFILE_BASE64`: base64-encoded iOS Development provisioning profile.
- `IOS_TEAM_ID`: Apple Developer Team ID.

Never commit certificates, profiles, passwords, or private keys. Add them only as encrypted GitHub Actions secrets.

## Device procedure
1. In Files, create a harmless test file that you own. Use a small text or plist file; do not use personal or app-private data.
2. Open the probe. Set **File provider label** to the location you are about to test: **On My iPhone**, **iCloud Drive**, or **Other**.
3. Tap **Choose file from Files** and select that test file from the matching location.
4. Save the complete report. The provider label is a manual test annotation; the app does not claim to verify the provider identity from the URL.
5. Fully close and reopen the probe, then tap **Test saved bookmark after relaunch**. Record the provider label, bookmark resolution, stale status, start result, read result, and matching stop.
6. Repeat steps 2–5 for the other provider, using a separate harmless file if practical.
7. For the restart comparison, restart the iPhone normally and run the saved-bookmark test again for each provider.

## Interpreting the results
- Every successful `startAccessingSecurityScopedResource()` must have exactly one matching `stopAccessingSecurityScopedResource()`.
- If start returns false, the probe does not attempt a scoped read on that basis and does not issue a matching stop.
- Read-after-stop success is ambiguous; it may reflect an already accessible URL, provider behavior, or caching.
- Bookmark resolution and a successful read apply only to the bookmark created from the document explicitly selected by the user.
- Compare the two provider-labelled runs; the label is manually selected and is not independent proof of the underlying storage provider.
- Do not select another app's private files, system folders, backups, or personal data. Do not enumerate containers, use private APIs, or attempt to bypass the platform sandbox.

## Relation to the AppState source audit
This matrix validates public document-picker/security-scope behavior and the probe's own bookmark handling. It does not directly execute BlobSwap's private extension-token calls or prove the static AppState observations have a security impact. Those source findings remain separate until independently reproduced in an authorized test build.
