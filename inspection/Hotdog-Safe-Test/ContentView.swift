import SwiftUI
import Foundation
import Darwin

@MainActor
final class SafeDiagnostics: ObservableObject {
    @Published var lines: [String] = []
    @Published var testPassed = false

    func run() {
        lines.removeAll()
        testPassed = false
        let process = ProcessInfo.processInfo
        add("Device: \(process.hostName)")
        add("OS: \(process.operatingSystemVersionString)")
        add("Bundle: \(Bundle.main.bundleIdentifier ?? "unknown")")
        add("UID: \(getuid())")

        do {
            let root = try FileManager.default.url(
                for: .documentDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let testDir = root.appendingPathComponent("HotdogSafeTest", isDirectory: true)
            try FileManager.default.createDirectory(at: testDir, withIntermediateDirectories: true)
            let testFile = testDir.appendingPathComponent("safe-check.txt")
            let payload = "Hotdog Safe Test OK — local app sandbox only — \(Date().ISO8601Format())"
            try Data(payload.utf8).write(to: testFile, options: .atomic)
            let readBack = try String(contentsOf: testFile, encoding: .utf8)
            guard readBack == payload else { throw SafeTestError.readbackMismatch }
            testPassed = true
            add("Local sandbox: PASS")
            add("Test directory: Documents/HotdogSafeTest")
            add("Write/read verification: PASS")
            add("No other app containers or system paths were accessed.")
        } catch {
            add("Local sandbox test: FAIL — \(error.localizedDescription)")
        }
    }

    func clear() { lines.removeAll() }
    private func add(_ value: String) { lines.append(value) }
}

private enum SafeTestError: LocalizedError {
    case readbackMismatch
    var errorDescription: String? { "The local test file did not match the written content." }
}

struct ContentView: View {
    @StateObject private var diagnostics = SafeDiagnostics()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hotd0g Safe Test")
                        .font(.title2.bold())
                    Text("Device diagnostics and a harmless read/write check inside this app’s own Documents folder.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                HStack {
                    Button("Run safe test") { diagnostics.run() }
                        .buttonStyle(.borderedProminent)
                    Button("Clear") { diagnostics.clear() }
                        .buttonStyle(.bordered)
                }
                if diagnostics.testPassed {
                    Label("Local test passed", systemImage: "checkmark.shield.fill")
                        .foregroundStyle(.green)
                }
                ScrollView {
                    Text(diagnostics.lines.joined(separator: "\n"))
                        .font(.system(.footnote, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .padding(12)
                .background(.secondary.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
            }
            .padding()
            .navigationTitle("Diagnostics")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
