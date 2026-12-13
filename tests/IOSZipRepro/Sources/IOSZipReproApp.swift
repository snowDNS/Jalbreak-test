import SwiftUI
import Foundation
import ZIPFoundation

@main
struct IOSZipReproApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}

@MainActor
final class ReproModel: ObservableObject {
    @Published var output = "Ready. This app creates and tests its own 64 KB synthetic ZIP."
    @Published var running = false

    func run() {
        guard !running else { return }
        running = true
        output = "Running…"
        defer { running = false }

        do {
            let result = try Reproduction.run()
            output = result
        } catch {
            output = "TEST SETUP FAILED\n\(error)\n\nNo external files were read."
        }
    }
}

struct ContentView: View {
    @StateObject private var model = ReproModel()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("ZIP expansion check")
                    .font(.largeTitle.bold())
                Text("Isolated diagnostic • ZIPFoundation 0.9.21")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("The test creates a 65,536-byte file inside this app's temporary directory, changes only the ZIP central-directory size field to 1 byte, and compares legacy extraction with the bounded extractor.")
                    .font(.body)
                Button {
                    model.run()
                } label: {
                    HStack {
                        if model.running { ProgressView().tint(.white) }
                        Text(model.running ? "Testing…" : "Run reproduction")
                            .fontWeight(.semibold)
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                }
                .buttonStyle(.borderedProminent)
                .disabled(model.running)
                ScrollView {
                    Text(model.output)
                        .font(.system(.footnote, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                Text("Scope: app-owned temporary files only. No imports, private APIs, other-app data, or sandbox access attempts.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .navigationTitle("ZIP Repro")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

enum Reproduction {
    static func run() throws -> String {
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent("IOSZipRepro-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: root) }

        let payload = root.appendingPathComponent("payload.bin")
        let archiveURL = root.appendingPathComponent("forged-size.zip")
        let legacyOutput = root.appendingPathComponent("legacy-output", isDirectory: true)
        let safeOutput = root.appendingPathComponent("safe-output", isDirectory: true)

        let payloadData = Data(repeating: 0x41, count: 65_536)
        try payloadData.write(to: payload)

        guard let archive = Archive(url: archiveURL, accessMode: .create) else {
            throw ReproError.archiveCreationFailed
        }
        try archive.addEntry(with: "payload.bin", fileURL: payload)

        var zipData = try Data(contentsOf: archiveURL)
        let centralDirectorySignature = Data([0x50, 0x4B, 0x01, 0x02])
        guard let signatureRange = zipData.range(of: centralDirectorySignature) else {
            throw ReproError.centralDirectoryNotFound
        }
        let sizeOffset = signatureRange.lowerBound + 24
        guard sizeOffset + 4 <= zipData.count else {
            throw ReproError.centralDirectoryTruncated
        }
        zipData.replaceSubrange(sizeOffset..<(sizeOffset + 4), with: [1, 0, 0, 0])
        try zipData.write(to: archiveURL, options: .atomic)

        var lines: [String] = []
        lines.append("DEVICE: \(UIDevice.current.systemName) \(UIDevice.current.systemVersion)")
        lines.append("ZIPFoundation: 0.9.21")
        lines.append("Synthetic payload: \(payloadData.count) bytes")
        lines.append("Central-directory uncompressed size: 1 byte")
        lines.append("")

        let limits = ArchiveBudgetLimits(
            maximumArchiveBytes: 1_048_576,
            maximumEntries: 4,
            maximumExpandedBytes: 64,
            maximumEntryBytes: 64
        )

        do {
            try ArchiveBudget.inspect(archiveAt: archiveURL, limits: limits)
            lines.append("METADATA PREFLIGHT: ACCEPTED (expected for this fixture)")
        } catch {
            lines.append("METADATA PREFLIGHT: REJECTED: \(error)")
        }

        do {
            try fm.unzipItem(at: archiveURL, to: legacyOutput)
            let extracted = try Data(contentsOf: legacyOutput.appendingPathComponent("payload.bin"))
            lines.append("LEGACY unzipItem: extracted \(extracted.count) bytes")
            lines.append("LEGACY RESULT: \(extracted.count == 65_536 ? "REPRODUCED" : "UNEXPECTED SIZE")")
        } catch {
            lines.append("LEGACY unzipItem: ERROR: \(error)")
        }

        do {
            try ArchiveBudget.extractSafely(archiveAt: archiveURL, to: safeOutput, limits: limits)
            lines.append("BOUNDED EXTRACTOR: UNEXPECTEDLY ACCEPTED")
        } catch {
            lines.append("BOUNDED EXTRACTOR: REJECTED: \(error)")
            lines.append("BOUNDED DESTINATION CLEANED: \(!fm.fileExists(atPath: safeOutput.path))")
        }

        lines.append("")
        lines.append("All test files were created under this app's temporary directory and removed after the run.")
        lines.append("This demonstrates archive expansion accounting behavior only; it does not demonstrate a device crash, system-wide DoS, remote exploit, or sandbox escape.")
        return lines.joined(separator: "\n")
    }
}

enum ReproError: Error {
    case archiveCreationFailed
    case centralDirectoryNotFound
    case centralDirectoryTruncated
}
