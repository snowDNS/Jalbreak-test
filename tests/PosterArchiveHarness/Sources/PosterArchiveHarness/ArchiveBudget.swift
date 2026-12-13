import Foundation
import ZIPFoundation

public struct ArchiveBudgetLimits: Equatable {
    public let maximumArchiveBytes: UInt64
    public let maximumEntries: Int
    public let maximumExpandedBytes: UInt64
    public let maximumEntryBytes: UInt64

    public init(
        maximumArchiveBytes: UInt64 = 32 * 1024 * 1024,
        maximumEntries: Int = 256,
        maximumExpandedBytes: UInt64 = 64 * 1024 * 1024,
        maximumEntryBytes: UInt64 = 16 * 1024 * 1024
    ) {
        self.maximumArchiveBytes = maximumArchiveBytes
        self.maximumEntries = maximumEntries
        self.maximumExpandedBytes = maximumExpandedBytes
        self.maximumEntryBytes = maximumEntryBytes
    }
}

public enum ArchiveEntryKind: Equatable {
    case file
    case directory
    case symbolicLink
}

public struct ArchiveEntryMetadata: Equatable {
    public let path: String
    public let expandedBytes: UInt64
    public let kind: ArchiveEntryKind

    public init(path: String, expandedBytes: UInt64, kind: ArchiveEntryKind) {
        self.path = path
        self.expandedBytes = expandedBytes
        self.kind = kind
    }
}

public enum ArchiveBudgetError: Error, Equatable {
    case archiveTooLarge
    case archiveSizeUnavailable
    case tooManyEntries
    case expandedSizeExceeded
    case entryTooLarge(String)
    case actualSizeMismatch(path: String, declared: UInt64, actual: UInt64)
    case unsafePath(String)
    case duplicatePath(String)
    case unsupportedEntryType(String)
    case destinationAlreadyExists
}

public enum ArchiveBudget {
    public static func validate(
        _ entries: [ArchiveEntryMetadata],
        limits: ArchiveBudgetLimits = ArchiveBudgetLimits()
    ) throws {
        guard entries.count <= limits.maximumEntries else {
            throw ArchiveBudgetError.tooManyEntries
        }

        var total: UInt64 = 0
        var seen = Set<String>()

        for entry in entries {
            try validate(entry, total: &total, seen: &seen, limits: limits)
        }
    }

    /// Checks archive metadata only. ZIP metadata is untrusted and must not be
    /// treated as proof of the actual number of bytes produced by decompression.
    public static func inspect(
        archiveAt url: URL,
        limits: ArchiveBudgetLimits = ArchiveBudgetLimits()
    ) throws {
        try checkCompressedSize(at: url, limits: limits)
        let archive = try Archive(url: url, accessMode: .read)
        var entryCount = 0
        var total: UInt64 = 0
        var seen = Set<String>()

        for entry in archive {
            guard entryCount < limits.maximumEntries else {
                throw ArchiveBudgetError.tooManyEntries
            }
            entryCount += 1

            try validate(
                ArchiveEntryMetadata(
                    path: entry.path,
                    expandedBytes: entry.uncompressedSize,
                    kind: kind(for: entry)
                ),
                total: &total,
                seen: &seen,
                limits: limits
            )
        }
    }

    /// Extracts into a new, test/app-owned destination. Actual decompressed
    /// chunks are counted as they arrive; a failed extraction removes the
    /// entire destination directory.
    public static func extractSafely(
        archiveAt url: URL,
        to destination: URL,
        limits: ArchiveBudgetLimits = ArchiveBudgetLimits()
    ) throws {
        try checkCompressedSize(at: url, limits: limits)
        guard !FileManager.default.fileExists(atPath: destination.path) else {
            throw ArchiveBudgetError.destinationAlreadyExists
        }

        let fileManager = FileManager.default
        try fileManager.createDirectory(at: destination, withIntermediateDirectories: false)
        var completed = false
        defer {
            if !completed {
                try? fileManager.removeItem(at: destination)
            }
        }

        let archive = try Archive(url: url, accessMode: .read)
        var entryCount = 0
        var totalExpanded: UInt64 = 0
        var seen = Set<String>()

        for entry in archive {
            guard entryCount < limits.maximumEntries else {
                throw ArchiveBudgetError.tooManyEntries
            }
            entryCount += 1

            let metadata = ArchiveEntryMetadata(
                path: entry.path,
                expandedBytes: entry.uncompressedSize,
                kind: kind(for: entry)
            )
            try validate(metadata, total: &totalExpanded, seen: &seen, limits: limits)

            let outputURL = try destinationURL(for: entry.path, under: destination)
            switch entry.type {
            case .symlink:
                throw ArchiveBudgetError.unsupportedEntryType(entry.path)
            case .directory:
                try fileManager.createDirectory(at: outputURL, withIntermediateDirectories: true)
            case .file:
                try fileManager.createDirectory(
                    at: outputURL.deletingLastPathComponent(),
                    withIntermediateDirectories: true
                )

                var fileData = Data()
                var actualEntryBytes: UInt64 = 0
                let remainingAggregate = limits.maximumExpandedBytes - totalExpanded
                let checksum = try archive.extract(
                    entry,
                    bufferSize: 64 * 1024,
                    consumer: { chunk in
                        let (nextEntry, entryOverflow) = actualEntryBytes.addingReportingOverflow(UInt64(chunk.count))
                        guard !entryOverflow, nextEntry <= limits.maximumEntryBytes else {
                            throw ArchiveBudgetError.entryTooLarge(entry.path)
                        }

                        let (nextAggregate, aggregateOverflow) = totalExpanded.addingReportingOverflow(UInt64(chunk.count))
                        guard !aggregateOverflow, nextAggregate <= limits.maximumExpandedBytes else {
                            throw ArchiveBudgetError.expandedSizeExceeded
                        }

                        actualEntryBytes = nextEntry
                        totalExpanded = nextAggregate
                        fileData.append(chunk)
                    }
                )

                guard actualEntryBytes == entry.uncompressedSize else {
                    throw ArchiveBudgetError.actualSizeMismatch(
                        path: entry.path,
                        declared: entry.uncompressedSize,
                        actual: actualEntryBytes
                    )
                }
                guard checksum == entry.checksum else {
                    throw Archive.ArchiveError.invalidCRC32
                }
                try fileData.write(to: outputURL, options: .atomic)
            }
        }

        completed = true
    }

    private static func checkCompressedSize(at url: URL, limits: ArchiveBudgetLimits) throws {
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        guard let fileSize = values?.fileSize, fileSize >= 0 else {
            throw ArchiveBudgetError.archiveSizeUnavailable
        }
        guard UInt64(fileSize) <= limits.maximumArchiveBytes else {
            throw ArchiveBudgetError.archiveTooLarge
        }
    }

    private static func kind(for entry: Entry) -> ArchiveEntryKind {
        switch entry.type {
        case .file: return .file
        case .directory: return .directory
        case .symlink: return .symbolicLink
        }
    }

    private static func validate(
        _ entry: ArchiveEntryMetadata,
        total: inout UInt64,
        seen: inout Set<String>,
        limits: ArchiveBudgetLimits
    ) throws {
        try validatePath(entry.path)

        guard seen.insert(entry.path).inserted else {
            throw ArchiveBudgetError.duplicatePath(entry.path)
        }
        guard entry.kind != .symbolicLink else {
            throw ArchiveBudgetError.unsupportedEntryType(entry.path)
        }
        guard entry.expandedBytes <= limits.maximumEntryBytes else {
            throw ArchiveBudgetError.entryTooLarge(entry.path)
        }

        let (nextTotal, overflow) = total.addingReportingOverflow(entry.expandedBytes)
        guard !overflow, nextTotal <= limits.maximumExpandedBytes else {
            throw ArchiveBudgetError.expandedSizeExceeded
        }
        total = nextTotal
    }

    private static func destinationURL(for path: String, under root: URL) throws -> URL {
        try validatePath(path)
        return path.split(separator: "/").reduce(root) {
            $0.appendingPathComponent(String($1), isDirectory: false)
        }
    }

    private static func validatePath(_ path: String) throws {
        guard !path.isEmpty,
              !path.hasPrefix("/"),
              !path.contains("\\"),
              !path.unicodeScalars.contains(where: { $0.value == 0 }) else {
            throw ArchiveBudgetError.unsafePath(path)
        }

        let components = path.split(separator: "/", omittingEmptySubsequences: true)
        guard !components.isEmpty,
              !components.contains(where: { $0 == "." || $0 == ".." }) else {
            throw ArchiveBudgetError.unsafePath(path)
        }
    }
}
