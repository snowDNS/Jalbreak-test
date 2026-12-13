# iOS security-scoped file diagnostic (safe device probe)

## Purpose
A minimal SwiftUI app to observe the documented security-scoped URL lifecycle for a file the user explicitly selects. It uses only the system file importer and public Foundation APIs.

It does **not** call private XPC services, consume sandbox extensions, forge bookmarks, inspect other app containers, or attempt to expand sandbox access.

## Cloud build with GitHub Actions
The workflow is `.github/workflows/ios-scope-probe.yml` on branch `test/ios-owned-files-diagnostics`.

- Every matching push builds the app and uploads both an unsigned `.app` ZIP and an unsigned `.ipa` packaged in the standard `Payload/` structure.
- Download `OwnedFilesScopeProbe-unsigned-IPA` from the workflow run and import the `.ipa` into AltStore/AltServer to have it signed with your own Apple ID.
- The optional automatic Apple Development signing path remains available if all four signing secrets below are configured; it is not required for the AltStore workflow.

Required repository Actions secrets (Settings → Secrets and variables → Actions):
- `IOS_CERTIFICATE_BASE64`: base64-encoded password-protected Apple Development certificate exported as a `.p12`.
- `IOS_CERTIFICATE_PASSWORD`: password used when exporting that `.p12`.
- `IOS_PROVISIONING_PROFILE_BASE64`: base64-encoded iOS Development provisioning profile.
- `IOS_TEAM_ID`: Apple Developer Team ID.

The provisioning profile must match bundle ID `com.snowdns.OwnedFilesScopeProbe`, the Apple Development certificate, and the test iPhone's registered UDID. Do not commit certificates, profiles, passwords, or private keys to the repository or send them in chat. Add them only as encrypted GitHub Actions secrets. A free Apple ID or an App Store distribution profile may not satisfy this device-install workflow; use a valid iOS Development profile.

Open the repository's Actions page and select the latest `iOS Scope Probe Build` run. Download the `OwnedFilesScopeProbe-unsigned-IPA` artifact, extract the ZIP if GitHub downloads the artifact as an archive, then import `OwnedFilesScopeProbe-unsigned.ipa` into AltStore. The separate `OwnedFilesScopeProbe-unsigned` ZIP contains the raw `.app` for diagnostics.

## Device procedure
1. Download `OwnedFilesScopeProbe-unsigned-IPA` from GitHub Actions, extract the artifact ZIP, and import the contained `.ipa` into AltStore so AltStore can sign and install it.
2. In the iPhone Files app, create a small plain-text file named `scope-probe.txt` in a location you control (for example, On My iPhone in a test folder).
3. Open this probe app and tap **Choose temporary text file**.
4. Select only that test file.
5. Copy the report text and save it with the test run notes. Repeat with the same test file a few times.
6. Confirm that `Successful starts` equals `Matching stop calls`. If start returns false, the app intentionally does not call stop.
7. Repeat with a second temporary text file created by you.

## Important interpretation limits
- A successful read after stop does not prove a scope leak; the URL may remain otherwise accessible or the OS may cache access.
- A failed read after stop does not prove that the OS revoked all access.
- This probe tests the file-importer security-scoped URL contract only. It does not reproduce BlobSwap's private bookmark-resolution flow or prove any sandbox escape.
- Do not select files belonging to other apps, system folders, backups, or personal data.
