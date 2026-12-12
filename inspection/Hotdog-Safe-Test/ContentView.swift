import SwiftUI
import Foundation
import Darwin
import MachO


private func loadedImageUUID(for imagePath: String) -> String? {
    for index in 0..<_dyld_image_count() {
        guard let rawName = _dyld_get_image_name(index),
              String(cString: rawName) == imagePath,
              let headerPointer = _dyld_get_image_header(index) else {
            continue
        }

        let header = UnsafeRawPointer(headerPointer)
        let magic = header.assumingMemoryBound(to: mach_header_64.self).pointee.magic
        guard magic == MH_MAGIC_64 else { return nil }

        let commandCount = header.assumingMemoryBound(to: mach_header_64.self).pointee.ncmds
        var commandPointer = header.advanced(by: MemoryLayout<mach_header_64>.size)

        for _ in 0..<commandCount {
            let command = commandPointer.assumingMemoryBound(to: load_command.self).pointee
            if command.cmd == LC_UUID {
                let uuidCommand = commandPointer.assumingMemoryBound(to: uuid_command.self).pointee
                return withUnsafeBytes(of: uuidCommand.uuid) { bytes in
                    bytes.map { String(format: "%02X", $0) }.joined()
                }
            }
            guard command.cmdsize >= MemoryLayout<load_command>.size else { return nil }
            commandPointer = commandPointer.advanced(by: Int(command.cmdsize))
        }
        return nil
    }
    return nil
}

@MainActor
final class SafeDiagnostics: ObservableObject {
    @Published var lines: [String] = []
    @Published var passedCount = 0
    @Published var failedCount = 0
    @Published var hasRun = false

    func run() {
        lines.removeAll()
        passedCount = 0
        failedCount = 0
        hasRun = true

        let process = ProcessInfo.processInfo
        addInfo("Device: \(process.hostName)")
        addInfo("OS: \(process.operatingSystemVersionString)")
        addInfo("Bundle: \(Bundle.main.bundleIdentifier ?? "unknown")")
        addInfo("UID: \(getuid())")

        #if targetEnvironment(simulator)
        addInfo("Environment: iOS Simulator")
        #else
        addInfo("Environment: physical-device build")
        #endif

        var systemInfo = utsname()
        uname(&systemInfo)
        let machineCapacity = MemoryLayout.size(ofValue: systemInfo.machine)
        let machine = withUnsafePointer(to: &systemInfo.machine) { pointer in
            pointer.withMemoryRebound(to: CChar.self, capacity: machineCapacity) {
                String(cString: $0)
            }
        }
        addInfo("Hardware architecture: \(machine)")

        // Resolve the public copyfile symbol in this process only.
        // This records symbol provenance; it does not call copyfile or touch protected paths.
        if let handle = dlopen(nil, RTLD_NOW) {
            if let symbol = dlsym(handle, "copyfile") {
                var symbolInfo = Dl_info()
                if dladdr(UnsafeRawPointer(symbol), &symbolInfo) != 0,
                   let imageName = symbolInfo.dli_fname {
                    addTest("copyfile symbol resolves in current process", passed: true)
                    let resolvedImagePath = String(cString: imageName)
                    addInfo("copyfile symbol image: \(resolvedImagePath)")
                    if let imageUUID = loadedImageUUID(for: resolvedImagePath) {
                        addTest("copyfile image Mach-O UUID available", passed: true)
                        addInfo("copyfile image UUID: \(imageUUID)")
                    } else {
                        addTest("copyfile image Mach-O UUID available", passed: false)
                        addInfo("The loaded image UUID could not be read from its in-memory Mach-O header.")
                    }
                } else {
                    addTest("copyfile symbol image lookup", passed: false)
                }
            } else {
                addTest("copyfile symbol resolves in current process", passed: false)
                addInfo("copyfile symbol was not exported through the current process lookup scope.")
            }
            dlclose(handle)
        } else {
            addTest("Current-process dynamic loader handle", passed: false)
        }

        let fileManager = FileManager.default
        do {
            let documents = try fileManager.url(
                for: .documentDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let caches = try fileManager.url(
                for: .cachesDirectory,
                in: .userDomainMask,
                appropriateFor: nil,
                create: true
            )
            let temporary = fileManager.temporaryDirectory
            // Resolve iOS container symlinks before comparing the data-container paths.
            let containerRoot = documents.deletingLastPathComponent()
                .resolvingSymlinksInPath().standardizedFileURL.path
            let dataLocations = [
                ("Documents", documents),
                ("Caches", caches)
            ]
            let dataLocationsInsideContainer = dataLocations.allSatisfy { _, url in
                let path = url.resolvingSymlinksInPath().standardizedFileURL.path
                return path == containerRoot || path.hasPrefix(containerRoot + "/")
            }
            addTest(
                "Documents and Caches stay inside app data container",
                passed: dataLocationsInsideContainer
            )
            if !dataLocationsInsideContainer {
                addInfo("Resolved data-container root: \(containerRoot)")
                for (name, url) in dataLocations {
                    addInfo("Resolved \(name) path: \(url.resolvingSymlinksInPath().standardizedFileURL.path)")
                }
            }

            var isTemporaryDirectory: ObjCBool = false
            let temporaryExists = fileManager.fileExists(
                atPath: temporary.resolvingSymlinksInPath().path,
                isDirectory: &isTemporaryDirectory
            )
            addTest(
                "Temporary directory exists and is a directory",
                passed: temporaryExists && isTemporaryDirectory.boolValue
            )
            for (name, url) in dataLocations + [("Temporary", temporary)] {
                addInfo("\(name) directory: \(url.lastPathComponent)")
            }

            let testDirectory = documents.appendingPathComponent("HotdogSafeTest", isDirectory: true)
            try fileManager.createDirectory(at: testDirectory, withIntermediateDirectories: true)
            let testFile = testDirectory.appendingPathComponent("safe-check-\(UUID().uuidString).txt")
            let payload = "Hotdog Safe Test — local-only — \(Date().ISO8601Format())"
            do {
                try Data(payload.utf8).write(to: testFile, options: .atomic)
                let readBack = try String(contentsOf: testFile, encoding: .utf8)
                addTest("Documents write/read round-trip", passed: readBack == payload)
                try fileManager.removeItem(at: testFile)
                addTest("Documents test file cleanup", passed: !fileManager.fileExists(atPath: testFile.path))
            } catch {
                addTest("Documents write/read and cleanup", passed: false, detail: error.localizedDescription)
            }

            // Exercise the public copyfile API only on two files created inside this app's sandbox.
            let copySource = testDirectory.appendingPathComponent("copyfile-source-\(UUID().uuidString).txt")
            let copyDestination = testDirectory.appendingPathComponent("copyfile-destination-\(UUID().uuidString).txt")
            let copyPayload = Data("copyfile-local-smoke-test".utf8)
            do {
                try copyPayload.write(to: copySource, options: .atomic)
                let copyResult = copySource.path.withCString { sourcePath in
                    copyDestination.path.withCString { destinationPath in
                        Darwin.copyfile(sourcePath, destinationPath, nil, copyfile_flags_t(COPYFILE_DATA))
                    }
                }
                let copiedPayload = try? Data(contentsOf: copyDestination)
                addTest(
                    "copyfile copies app-owned file data",
                    passed: copyResult == 0 && copiedPayload == copyPayload,
                    detail: copyResult == 0 ? nil : "errno=\(errno)"
                )
                try? fileManager.removeItem(at: copySource)
                try? fileManager.removeItem(at: copyDestination)
                let cleaned = !fileManager.fileExists(atPath: copySource.path)
                    && !fileManager.fileExists(atPath: copyDestination.path)
                addTest("copyfile smoke-test cleanup", passed: cleaned)
            } catch {
                addTest("copyfile app-sandbox smoke test", passed: false, detail: error.localizedDescription)
                try? fileManager.removeItem(at: copySource)
                try? fileManager.removeItem(at: copyDestination)
            }

            let tempFile = temporary.appendingPathComponent("hotdog-safe-\(UUID().uuidString).tmp")
            do {
                try Data("temporary-check".utf8).write(to: tempFile, options: .atomic)
                let readBack = try Data(contentsOf: tempFile)
                addTest("Temporary-directory write/read", passed: String(data: readBack, encoding: .utf8) == "temporary-check")
                try? fileManager.removeItem(at: tempFile)
            } catch {
                addTest("Temporary-directory write/read", passed: false, detail: error.localizedDescription)
            }
        } catch {
            addTest("App container access", passed: false, detail: error.localizedDescription)
        }

        let bundleID = Bundle.main.bundleIdentifier
        addTest("Expected app bundle identifier", passed: bundleID == "com.snowdns.hotdogsafetest")
        addInfo("Scope: this app's own sandbox only; no other app containers or system paths were inspected.")
    }

    func clear() {
        lines.removeAll()
        passedCount = 0
        failedCount = 0
        hasRun = false
    }

    private func addInfo(_ value: String) {
        lines.append(value)
    }

    private func addTest(_ name: String, passed: Bool, detail: String? = nil) {
        if passed { passedCount += 1 } else { failedCount += 1 }
        let status = passed ? "PASS" : "FAIL"
        lines.append("[\(status)] \(name)\(detail.map { " — " + $0 } ?? "")")
    }
}

struct ContentView: View {
    @StateObject private var diagnostics = SafeDiagnostics()

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hotd0g Safe Test")
                        .font(.title2.bold())
                    Text("Extended iOS diagnostics. All file checks stay inside this app's own sandbox.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Button("Run safe test") { diagnostics.run() }
                        .buttonStyle(.borderedProminent)
                    Button("Clear") { diagnostics.clear() }
                        .buttonStyle(.bordered)
                }

                if diagnostics.hasRun {
                    HStack(spacing: 14) {
                        Label("\(diagnostics.passedCount) PASS", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Label("\(diagnostics.failedCount) FAIL", systemImage: "xmark.circle.fill")
                            .foregroundColor(diagnostics.failedCount == 0 ? Color.secondary : Color.red)
                    }
                    .font(.subheadline.bold())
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
