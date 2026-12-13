# iOS security-scoped file diagnostic (safe device probe)

## Purpose
A minimal SwiftUI app to observe the documented security-scoped URL lifecycle for a file the user explicitly selects. It uses only the system file importer and public Foundation APIs.

It does **not** call private XPC services, consume sandbox extensions, forge bookmarks, inspect other app containers, or attempt to expand sandbox access.

## Device procedure
1. Build and install this app using Xcode on a Mac with a valid development signing team and a provisioning profile for the test iPhone.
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

## Build requirement
This is an iOS app source file. An iPhone cannot compile/sign this project by itself with a-Shell mini. Building and installing requires Xcode on macOS and a development signing setup. A simulator build is not a substitute for a physical-device run.
