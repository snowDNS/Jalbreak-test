# Hotd0g Safe Test (clean-room diagnostic shell)

This is a deliberately isolated SwiftUI diagnostic screen. It does **not** include or call the original Hotd0g shim, XPC service, bookmark manipulation, inode sweep, PhotosFileProvider traversal, or sandbox-extension APIs.

## What it checks
- iOS version string, bundle identifier, and process UID.
- A harmless write/read-back test in this app's own `Documents/HotdogSafeTest` directory.

## Integration
1. Create a new iOS App project in Xcode (SwiftUI, Swift).
2. Replace the generated `ContentView.swift` with the supplied file.
3. Keep the generated app entry point (`@main App`) from Xcode.
4. Build and run on a test device. This is a safe diagnostics shell, **not a jailbreak** and does not validate the Hotd0g vulnerability.

Do not add the original `Hotd0gShim.m` or its bridging header to this safe target.
