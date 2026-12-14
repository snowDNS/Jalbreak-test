import Foundation
import XCTest
import ZIPFoundation
@testable import PosterArchiveHarness

final class ArchiveBudgetTests: XCTestCase {
    func testAcceptsSmallSyntheticArchive() throws {
        let archive = try makeArchive(files: [
            "one.txt": Data("one".utf8),
            "nested/two.txt": Data("two".utf8)
        ])

        XCTAssertNoThrow(try ArchiveBudget.inspect(archiveAt: archive))
    }

    func testRejectsSyntheticArchiveAboveCompressedByteLimit() throws {
        let archive = try makeArchive(files: [
            "payload.bin": Data(repeating: 0x41, count: 512)
        ])

        XCTAssertThrowsError(
            try ArchiveBudget.inspect(
                archiveAt: archive,
                limits: ArchiveBudgetLimits(
                    maximumArchiveBytes: 1,
                    maximumEntries: 10,
                    maximumExpandedBytes: 1024,
                    maximumEntryBytes: 1024
                )
            )
        ) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .archiveTooLarge)
        }
    }

    func testRejectsSyntheticArchiveWithTooManyEntries() throws {
        let archive = try makeArchive(files: [
            "one.txt": Data("1".utf8),
            "two.txt": Data("2".utf8)
        ])

        XCTAssertThrowsError(
            try ArchiveBudget.inspect(
                archiveAt: archive,
                limits: ArchiveBudgetLimits(
                    maximumEntries: 1,
                    maximumExpandedBytes: 1024,
                    maximumEntryBytes: 1024
                )
            )
        ) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .tooManyEntries)
        }
    }

    func testRejectsSyntheticArchiveWithOversizedEntry() throws {
        let archive = try makeArchive(files: [
            "large.bin": Data(repeating: 0x41, count: 128)
        ])

        XCTAssertThrowsError(
            try ArchiveBudget.inspect(
                archiveAt: archive,
                limits: ArchiveBudgetLimits(
                    maximumEntries: 10,
                    maximumExpandedBytes: 1024,
                    maximumEntryBytes: 64
                )
            )
        ) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .entryTooLarge("large.bin"))
        }
    }

    func testRejectsSyntheticArchiveWithExcessiveAggregateSize() throws {
        let archive = try makeArchive(files: [
            "first.bin": Data(repeating: 0x41, count: 40),
            "second.bin": Data(repeating: 0x42, count: 40)
        ])

        XCTAssertThrowsError(
            try ArchiveBudget.inspect(
                archiveAt: archive,
                limits: ArchiveBudgetLimits(
                    maximumEntries: 10,
                    maximumExpandedBytes: 64,
                    maximumEntryBytes: 64
                )
            )
        ) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .expandedSizeExceeded)
        }
    }

    func testRejectsTraversalAndAbsolutePaths() {
        let traversal = [ArchiveEntryMetadata(path: "../outside.txt", expandedBytes: 1, kind: .file)]
        let absolute = [ArchiveEntryMetadata(path: "/outside.txt", expandedBytes: 1, kind: .file)]

        XCTAssertThrowsError(try ArchiveBudget.validate(traversal)) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .unsafePath("../outside.txt"))
        }
        XCTAssertThrowsError(try ArchiveBudget.validate(absolute)) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .unsafePath("/outside.txt"))
        }
    }

    func testRejectsDuplicatePaths() {
        let entries = [
            ArchiveEntryMetadata(path: "same.txt", expandedBytes: 1, kind: .file),
            ArchiveEntryMetadata(path: "same.txt", expandedBytes: 2, kind: .file)
        ]

        XCTAssertThrowsError(try ArchiveBudget.validate(entries)) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .duplicatePath("same.txt"))
        }
    }

    func testRejectsSymbolicLinks() {
        let entries = [
            ArchiveEntryMetadata(path: "link", expandedBytes: 8, kind: .symbolicLink)
        ]

        XCTAssertThrowsError(try ArchiveBudget.validate(entries)) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .unsupportedEntryType("link"))
        }
    }


    func testMetadataPreflightDoesNotBoundActualLegacyUnzipOutput() throws {
        let expectedBytes = 64 * 1024
        let archive = try makeArchive(files: [
            "payload.bin": Data(repeating: 0x41, count: expectedBytes)
        ])
        try rewriteCentralDirectoryUncompressedSize(in: archive, to: 1)

        let limits = ArchiveBudgetLimits(
            maximumArchiveBytes: 1024 * 1024,
            maximumEntries: 8,
            maximumExpandedBytes: 64,
            maximumEntryBytes: 64
        )

        // The metadata-only preflight sees the forged one-byte declaration.
        XCTAssertNoThrow(try ArchiveBudget.inspect(archiveAt: archive, limits: limits))

        // Reproduce the archived app's ZIPFoundation unzipItem call, but only
        // inside a fresh temporary directory and with a 64 KiB fixture.
        let legacyOutput = FileManager.default.temporaryDirectory
            .appendingPathComponent("LegacyUnzipFixture-\\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: legacyOutput, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: legacyOutput) }

        try FileManager.default.unzipItem(at: archive, to: legacyOutput)
        let extracted = legacyOutput.appendingPathComponent("payload.bin")
        let actualSize = try FileManager.default.attributesOfItem(atPath: extracted.path)[.size] as? NSNumber
        XCTAssertEqual(actualSize?.intValue, expectedBytes)
    }

    func testBoundedExtractorRejectsActualInflatedBytesAndCleansDestination() throws {
        let archive = try makeArchive(files: [
            "payload.bin": Data(repeating: 0x42, count: 64 * 1024)
        ])
        try rewriteCentralDirectoryUncompressedSize(in: archive, to: 1)

        let limits = ArchiveBudgetLimits(
            maximumArchiveBytes: 1024 * 1024,
            maximumEntries: 8,
            maximumExpandedBytes: 64,
            maximumEntryBytes: 64
        )
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoundedUnzipFixture-\\(UUID().uuidString)", isDirectory: true)

        XCTAssertThrowsError(
            try ArchiveBudget.extractSafely(archiveAt: archive, to: destination, limits: limits)
        ) { error in
            XCTAssertEqual(error as? ArchiveBudgetError, .entryTooLarge("payload.bin"))
        }
        XCTAssertFalse(FileManager.default.fileExists(atPath: destination.path))
    }

    func testBoundedExtractorWritesOrdinarySyntheticArchive() throws {
        let archive = try makeArchive(files: [
            "nested/ordinary.txt": Data("bounded extraction".utf8)
        ])
        let destination = FileManager.default.temporaryDirectory
            .appendingPathComponent("BoundedUnzipSuccess-\\(UUID().uuidString)", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: destination) }

        XCTAssertNoThrow(try ArchiveBudget.extractSafely(archiveAt: archive, to: destination))
        let extracted = destination.appendingPathComponent("nested/ordinary.txt")
        XCTAssertEqual(try Data(contentsOf: extracted), Data("bounded extraction".utf8))
    }

    private func rewriteCentralDirectoryUncompressedSize(in archiveURL: URL, to size: UInt32) throws {
        var bytes = try Data(contentsOf: archiveURL)
        let signature = Data([0x50, 0x4B, 0x01, 0x02])
        guard let range = bytes.range(of: signature) else {
            throw NSError(domain: "ArchiveBudgetTests", code: 1)
        }

        // ZIP central-directory header: uncompressed-size field begins 24 bytes
        // after the central-directory signature. Keep the compressed payload,
        // CRC, and local header intact; only falsify the declared size.
        let offset = range.lowerBound + 24
        let littleEndian = withUnsafeBytes(of: size.littleEndian, Array.init)
        bytes.replaceSubrange(offset..<(offset + 4), with: littleEndian)
        try bytes.write(to: archiveURL, options: .atomic)
    }

    private func makeArchive(files: [String: Data]) throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("PosterArchiveHarness-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        addTeardownBlock {
            try? FileManager.default.removeItem(at: root)
        }

        for (relativePath, data) in files {
            let destination = root.appendingPathComponent(relativePath)
            try FileManager.default.createDirectory(
                at: destination.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try data.write(to: destination)
        }

        let archiveURL = root.deletingLastPathComponent()
            .appendingPathComponent("\(UUID().uuidString).zip")
        try FileManager.default.zipItem(
            at: root,
            to: archiveURL,
            shouldKeepParent: false,
            compressionMethod: .deflate
        )
        addTeardownBlock {
            try? FileManager.default.removeItem(at: archiveURL)
        }
        return archiveURL
    }
}
