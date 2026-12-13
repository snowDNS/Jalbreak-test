import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main
struct OwnedFilesScopeProbeApp: App {
    var body: some Scene {
        WindowGroup { ProbeView() }
    }
}

struct ProbeView: View {
    @State private var report = "Ready. Choose a file you own from Files."
    @State private var startTrue = 0
    @State private var stopCalls = 0
    @State private var importedCount = 0
    @State private var showingPicker = false
    @State private var hasSavedBookmark = UserDefaults.standard.data(forKey: "OwnedFilesScopeProbe.bookmark") != nil
    @State private var selectedProvider = UserDefaults.standard.string(forKey: "OwnedFilesScopeProbe.provider") ?? "On My iPhone"
    private let providerOptions = ["On My iPhone", "iCloud Drive", "Other"]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Security-scope diagnostic")
                    .font(.title2.bold())
                Text("Choose a file you own, such as pairingFile.plist. This probe does not access other apps' containers or use private iOS APIs.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Successful starts: \(startTrue)")
                Text("Matching stop calls: \(stopCalls)")
                Text("Files tested: \(importedCount)")
                Picker("File provider label", selection: $selectedProvider) {
                    ForEach(providerOptions, id: \.self) { provider in
                        Text(provider).tag(provider)
                    }
                }
                .pickerStyle(.menu)
                Text("Choose the matching location label before selecting the document.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("Choose file from Files") {
                    showingPicker = true
                }
                .buttonStyle(.borderedProminent)
                Button("Test saved bookmark after relaunch") {
                    runSavedBookmarkProbe()
                }
                .buttonStyle(.bordered)
                .disabled(!hasSavedBookmark)
                Text(hasSavedBookmark ? "A bookmark is saved on this device." : "No saved bookmark yet.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ScrollView {
                    Text(report)
                        .font(.system(.footnote, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                Spacer()
            }
            .padding()
            .sheet(isPresented: $showingPicker) {
                NativeDocumentPicker(
                    onPick: { url in
                        showingPicker = false
                        runProbe(url)
                    },
                    onCancel: {
                        showingPicker = false
                        report = "File picker cancelled."
                    }
                )
                .ignoresSafeArea()
            }
        }
    }

    private func runSavedBookmarkProbe() {
        guard let bookmark = UserDefaults.standard.data(forKey: "OwnedFilesScopeProbe.bookmark") else {
            report = "No saved bookmark is available. Select a file first."
            hasSavedBookmark = false
            return
        }

        let savedProvider = UserDefaults.standard.string(forKey: "OwnedFilesScopeProbe.provider") ?? "not recorded (older build)"
        var lines = ["Saved bookmark test", "Provider label: \(savedProvider)", "Bookmark bytes: \(bookmark.count)"]
        do {
            var isStale = false
            let restoredURL = try URL(
                resolvingBookmarkData: bookmark,
                options: [],
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            lines.append("Bookmark resolution: success")
            lines.append("Bookmark stale: \(isStale)")
            lines.append("Restored filename: \(restoredURL.lastPathComponent)")

            let started = restoredURL.startAccessingSecurityScopedResource()
            let accessStatus = started ? "true" : "false"
            lines.append("startAccessing restored URL: \(accessStatus)")
            if started {
                do {
                    let data = try Data(contentsOf: restoredURL)
                    lines.append("Read restored URL: success (\(data.count) bytes)")
                } catch {
                    lines.append("Read restored URL: failed (\(error.localizedDescription))")
                }
                restoredURL.stopAccessingSecurityScopedResource()
                lines.append("stopAccessing restored URL: called once")
            } else {
                lines.append("No read attempted because security-scope access did not start.")
            }
        } catch {
            lines.append("Bookmark resolution: failed (\(error.localizedDescription))")
        }

        lines.append("Interpretation: tests only the user-selected bookmark saved by this app; no other app data is accessed.")
        report = lines.joined(separator: "\n")
    }

    private func runProbe(_ url: URL) {
        importedCount += 1
        var lines: [String] = []
        lines.append("Test #\(importedCount)")
        lines.append("Selected filename: \(url.lastPathComponent)")
        lines.append("Provider label: \(selectedProvider) (user-selected label; not OS-verified)")
        lines.append("No file contents or full paths are logged.")

        let started = url.startAccessingSecurityScopedResource()
        if started {
            startTrue += 1
            lines.append("startAccessing: true")
        } else {
            lines.append("startAccessing: false (no matching stop will be issued)")
        }

        // Create and persist a standard iOS URL bookmark while the picker grant is active.
        do {
            let bookmark = try url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            UserDefaults.standard.set(bookmark, forKey: "OwnedFilesScopeProbe.bookmark")
            UserDefaults.standard.set(selectedProvider, forKey: "OwnedFilesScopeProbe.provider")
            hasSavedBookmark = true
            lines.append("Bookmark creation: success (\(bookmark.count) bytes)")
        } catch {
            lines.append("Bookmark creation: failed (\(error.localizedDescription))")
        }

        do {
            let data = try Data(contentsOf: url)
            lines.append("Direct read while scope active: success (\(data.count) bytes)")
        } catch {
            lines.append("Direct read while scope active: failed (\(error.localizedDescription))")
        }

        // Public API path for coordinated reads from document providers.
        var coordinationError: NSError?
        var coordinatedRead: String? = nil
        let coordinator = NSFileCoordinator(filePresenter: nil)
        coordinator.coordinate(readingItemAt: url, options: [], error: &coordinationError) { coordinatedURL in
            do {
                let coordinatedData = try Data(contentsOf: coordinatedURL)
                coordinatedRead = "success (\(coordinatedData.count) bytes)"
            } catch {
                coordinatedRead = "failed (\(error.localizedDescription))"
            }
        }
        if let coordinatedRead {
            lines.append("NSFileCoordinator read: \(coordinatedRead)")
        } else if let coordinationError {
            lines.append("NSFileCoordinator read: coordination failed (\(coordinationError.localizedDescription))")
        } else {
            lines.append("NSFileCoordinator read: accessor was not called")
        }

        if started {
            url.stopAccessingSecurityScopedResource()
            stopCalls += 1
            lines.append("stopAccessing: called once for successful start")
        }

        do {
            _ = try Data(contentsOf: url)
            lines.append("Read after stop: success (may be normal for cached/already-accessible URLs)")
        } catch {
            lines.append("Read after stop: failed (\(error.localizedDescription))")
        }

        lines.append("Balance so far: successful starts = \(startTrue), matching stops = \(stopCalls)")
        lines.append("Interpretation: basic user-selected file lifecycle probe only; not a sandbox-escape test.")
        report = lines.joined(separator: "\n")
    }
}

private struct NativeDocumentPicker: UIViewControllerRepresentable {
    let onPick: (URL) -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick, onCancel: onCancel)
    }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: false)
        picker.delegate = context.coordinator
        picker.allowsMultipleSelection = false
        return picker
    }

    func updateUIViewController(_ controller: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        private let onPick: (URL) -> Void
        private let onCancel: () -> Void

        init(onPick: @escaping (URL) -> Void, onCancel: @escaping () -> Void) {
            self.onPick = onPick
            self.onCancel = onCancel
        }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else {
                onCancel()
                return
            }
            onPick(url)
        }

        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            onCancel()
        }
    }
}
