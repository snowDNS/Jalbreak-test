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
    case unsafePath(String)
    case duplicatePath(String)
    case unsupportedEntryType(String)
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

    public static func inspect(
        archiveAt url: URL,
        limits: ArchiveBudgetLimits = ArchiveBudgetLimits()
    ) throws {
        // Check the compressed file size before ZIPFoundation opens its
        // directory and before any archive bytes are loaded for extraction.
        let values = try? url.resourceValues(forKeys: [.fileSizeKey])
        guard let fileSize = values?.fileSize, fileSize >= 0 else {
            throw ArchiveBudgetError.archiveSizeUnavailable
        }
        guard UInt64(fileSize) <= limits.maximumArchiveBytes else {
            throw ArchiveBudgetError.archiveTooLarge
        }

        let archive = try Archive(url: url, accessMode: .read)
        var entryCount = 0
        var total: UInt64 = 0
        var seen = Set<String>()

        // Enforce the count while iterating. Do not first materialize metadata
        // for every archive entry, which would add an unbounded allocation.
        for entry in archive {
            guard entryCount < limits.maximumEntries else {
                throw ArchiveBudgetError.tooManyEntries
            }
            entryCount += 1

            let kind: ArchiveEntryKind
            switch entry.type {
            case .file:
                kind = .file
            case .directory:
                kind = .directory
            case .symlink:
                kind = .symbolicLink
            }

            try validate(
                ArchiveEntryMetadata(
                    path: entry.path,
                    expandedBytes: entry.uncompressedSize,
                    kind: kind
                ),
                total: &total,
                seen: &seen,
                limits: limits
            )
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
