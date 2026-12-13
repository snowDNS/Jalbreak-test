import SwiftUI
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
    @State private var showingImporter = false

    // Accept ordinary text and Apple property-list files, including .plist.
    private let supportedTypes: [UTType] = [.plainText, .propertyList, .xml]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Security-scope diagnostic")
                    .font(.title2.bold())
                Text("Choose a file you own, such as a .txt or .plist file. This probe does not access other apps' containers or use private iOS APIs.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text("Successful starts: \\(startTrue)")
                Text("Matching stop calls: \\(stopCalls)")
                Text("Files tested: \\(importedCount)")
                Button("Choose file from Files") {
                    showingImporter = true
                }
                .buttonStyle(.borderedProminent)
                ScrollView {
                    Text(report)
                        .font(.system(.footnote, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                Spacer()
            }
            .padding()
            .fileImporter(isPresented: $showingImporter,
                          allowedContentTypes: supportedTypes,
                          allowsMultipleSelection: false,
                          onCompletion: handleImport)
        }
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            report = "Picker error: \\(error.localizedDescription)"
        case .success(let urls):
            guard let url = urls.first else {
                report = "No file selected."
                return
            }
            runProbe(url)
        }
    }

    private func runProbe(_ url: URL) {
        importedCount += 1
        var lines: [String] = []
        lines.append("Test #\\(importedCount)")
        lines.append("Selected filename: \\(url.lastPathComponent)")
        lines.append("No file contents or full paths are logged.")

        let started = url.startAccessingSecurityScopedResource()
        if started {
            startTrue += 1
            lines.append("startAccessing: true")
        } else {
            lines.append("startAccessing: false (no matching stop will be issued)")
        }

        do {
            let data = try Data(contentsOf: url)
            lines.append("Read while scope active: success (\\(data.count) bytes)")
        } catch {
            lines.append("Read while scope active: failed (\\(error.localizedDescription))")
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
            lines.append("Read after stop: failed (\\(error.localizedDescription))")
        }

        lines.append("Balance so far: successful starts = \\(startTrue), matching stops = \\(stopCalls)")
        lines.append("Interpretation: basic file-importer lifecycle probe only; not a sandbox-escape test.")
        report = lines.joined(separator: "\\n")
    }
}
