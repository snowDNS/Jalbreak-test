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
