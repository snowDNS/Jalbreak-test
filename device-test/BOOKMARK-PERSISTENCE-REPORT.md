# Bookmark Persistence Report

Date: 2026-12-13
Project: OwnedFilesScopeProbe
Platform: iPhone / iOS (device-reported test output)

## Scope

This report records tests of security-scoped bookmarks created by this app for harmless documents explicitly selected by the user through the iOS document picker.

The provider names ("On My iPhone" and "iCloud Drive") are manually selected labels in the app. They are annotations supplied by the tester, not provider identities independently verified by the operating system.

No file contents or full paths were logged. No other app's private data, system folders, backups, private APIs, or sandbox-bypass techniques were used.

## Results

Both provider-labelled test files were readable while security-scoped access was active. For each, direct reading and NSFileCoordinator reading succeeded and returned 9,878 bytes. After stopping access, reading was denied, as expected.

| Check | On My iPhone | iCloud Drive |
|---|---:|---:|
| Initial bookmark creation | 2,000 bytes | 1,884 bytes |
| Bookmark resolution after app relaunch | Success | Success |
| Bookmark stale after app relaunch | false | false |
| Restored startAccessing | true | true |
| Restored file read | Success (9,878 bytes) | Success (9,878 bytes) |
| stopAccessing | Called once | Called once |
| Bookmark resolution after full device restart | Success | Success |
| Bookmark stale after full device restart | false | false |
| Restored startAccessing after full device restart | true | true |
| Restored file read after full device restart | Success (9,878 bytes) | Success (9,878 bytes) |
| stopAccessing after full device restart | Called once | Called once |

The post-reboot saved-bookmark output reported 2,000 bookmark bytes for both provider-labelled tests. Bookmark byte lengths are recorded as observed and are not treated as a security property.

## Interpretation

On this tested device and with these user-selected documents, both provider-labelled bookmarks resolved successfully after app relaunch and after a full device restart. The app reacquired scoped access and read the selected document, then called stopAccessing once.

These observations demonstrate persistence and restoration of the app's own user-authorized document bookmarks through the tested lifecycle. They do **not** demonstrate a sandbox escape, access to another app's private container, privilege escalation, or access beyond the permissions granted by iOS.

## Reproduction checklist

1. Select a harmless test document using the app's document picker.
2. Record the provider label selected by the tester.
3. Run the initial scope and bookmark test.
4. Relaunch the app and run the saved-bookmark test without reselecting the document.
5. Fully restart the iPhone and run the saved-bookmark test again without reselecting the document.
6. Confirm resolution succeeds, stale is false, startAccessing returns true, the read succeeds, and stopAccessing is called once.
7. Repeat independently for the other provider-labelled location.

## Limitations

- Provider labels are manual annotations, not OS-verified metadata.
- Results apply to the tested device, iOS version, document provider state, and selected files.
- This is a functional lifecycle probe using public iOS APIs, not a comprehensive security assessment.
