import XCTest
@testable import AppStateLifecycleHarness

private final class MockScopeAccess: SecurityScopeAccessing {
    var startResults: [String: Bool] = [:]
    private(set) var startCalls: [String] = []
    private(set) var stopCalls: [String] = []

    func startAccessing(_ resourceID: String) -> Bool {
        startCalls.append(resourceID)
        return startResults[resourceID] ?? true
    }

    func stopAccessing(_ resourceID: String) {
        stopCalls.append(resourceID)
    }
}

final class ScopedResourceLedgerTests: XCTestCase {
    func testAppOwnedResourceDoesNotStartOrStopExternalScope() {
        let mock = MockScopeAccess()
        let ledger = ScopedResourceLedger(access: mock)

        XCTAssertEqual(ledger.register("download-1", origin: .appOwned), .registered)
        ledger.remove("download-1")

        XCTAssertEqual(mock.startCalls, [])
        XCTAssertEqual(mock.stopCalls, [])
    }

    func testPickerResourcePairsSuccessfulStartWithOneStop() {
        let mock = MockScopeAccess()
        let ledger = ScopedResourceLedger(access: mock)

        XCTAssertEqual(ledger.register("picked-1", origin: .documentPicker), .registered)
        ledger.remove("picked-1")
        ledger.remove("picked-1")

        XCTAssertEqual(mock.startCalls, ["picked-1"])
        XCTAssertEqual(mock.stopCalls, ["picked-1"])
    }

    func testFailedPickerStartIsNotRegisteredOrStopped() {
        let mock = MockScopeAccess()
        mock.startResults["picked-fail"] = false
        let ledger = ScopedResourceLedger(access: mock)

        XCTAssertEqual(ledger.register("picked-fail", origin: .documentPicker), .scopeStartFailed)
        XCTAssertFalse(ledger.registeredResourceIDs.contains("picked-fail"))
        ledger.remove("picked-fail")
        ledger.clear()

        XCTAssertEqual(mock.startCalls, ["picked-fail"])
        XCTAssertEqual(mock.stopCalls, [])
    }

    func testClearStopsOnlyResourcesWhoseScopesStarted() {
        let mock = MockScopeAccess()
        let ledger = ScopedResourceLedger(access: mock)

        XCTAssertEqual(ledger.register("picked-a", origin: .documentPicker), .registered)
        XCTAssertEqual(ledger.register("owned-b", origin: .appOwned), .registered)
        XCTAssertEqual(ledger.register("picked-c", origin: .documentPicker), .registered)

        ledger.clear()
        ledger.clear()

        XCTAssertEqual(Set(mock.stopCalls), Set(["picked-a", "picked-c"]))
        XCTAssertEqual(mock.stopCalls.count, 2)
        XCTAssertTrue(ledger.registeredResourceIDs.isEmpty)
    }

    func testDuplicateRegistrationDoesNotStartTwice() {
        let mock = MockScopeAccess()
        let ledger = ScopedResourceLedger(access: mock)

        XCTAssertEqual(ledger.register("picked-dup", origin: .documentPicker), .registered)
        XCTAssertEqual(ledger.register("picked-dup", origin: .documentPicker), .alreadyRegistered)
        ledger.remove("picked-dup")

        XCTAssertEqual(mock.startCalls, ["picked-dup"])
        XCTAssertEqual(mock.stopCalls, ["picked-dup"])
    }

    func testRemovingUnknownResourceIsNoOp() {
        let mock = MockScopeAccess()
        let ledger = ScopedResourceLedger(access: mock)

        ledger.remove("not-registered")

        XCTAssertEqual(mock.stopCalls, [])
    }
}
