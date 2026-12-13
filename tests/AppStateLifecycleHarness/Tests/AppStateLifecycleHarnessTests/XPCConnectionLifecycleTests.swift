import XCTest
@testable import AppStateLifecycleHarness

final class XPCConnectionLifecycleTests: XCTestCase {
    func testProxyIsReusableOnlyAfterConnectionCompletes() {
        let lifecycle = XPCConnectionLifecycle()

        XCTAssertFalse(lifecycle.mayReuseProxy)
        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.state, .connecting)
        XCTAssertFalse(lifecycle.mayReuseProxy)

        lifecycle.didConnect()
        XCTAssertEqual(lifecycle.state, .connected)
        XCTAssertTrue(lifecycle.mayReuseProxy)
    }

    func testInterruptionDisablesProxyReuseUntilReconnectCompletes() {
        let lifecycle = XPCConnectionLifecycle()
        lifecycle.beginConnection()
        lifecycle.didConnect()

        lifecycle.wasInterrupted()
        XCTAssertEqual(lifecycle.state, .interrupted)
        XCTAssertFalse(lifecycle.mayReuseProxy)

        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.state, .connecting)
        XCTAssertFalse(lifecycle.mayReuseProxy)
        lifecycle.didConnect()
        XCTAssertTrue(lifecycle.mayReuseProxy)
    }

    func testInvalidationRequiresExplicitResetBeforeReconnect() {
        let lifecycle = XPCConnectionLifecycle()
        lifecycle.beginConnection()
        lifecycle.didConnect()

        lifecycle.wasInvalidated()
        XCTAssertEqual(lifecycle.state, .invalidated)
        XCTAssertFalse(lifecycle.mayReuseProxy)

        let generationBeforeRejectedAttempt = lifecycle.generation
        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.state, .invalidated)
        XCTAssertEqual(lifecycle.generation, generationBeforeRejectedAttempt)

        lifecycle.resetAfterInvalidation()
        XCTAssertEqual(lifecycle.state, .disconnected)
        lifecycle.beginConnection()
        lifecycle.didConnect()
        XCTAssertTrue(lifecycle.mayReuseProxy)
    }

    func testInvalidationDuringConnectionCannotBePromotedByStaleCallback() {
        let lifecycle = XPCConnectionLifecycle()
        lifecycle.beginConnection()
        lifecycle.wasInvalidated()

        XCTAssertEqual(lifecycle.state, .invalidated)
        lifecycle.didConnect()
        XCTAssertEqual(lifecycle.state, .invalidated)
        XCTAssertFalse(lifecycle.mayReuseProxy)
    }

    func testProxyErrorInvalidatesCachedConnection() {
        let lifecycle = XPCConnectionLifecycle()
        lifecycle.beginConnection()
        lifecycle.didConnect()

        lifecycle.proxyFailed()

        XCTAssertEqual(lifecycle.state, .invalidated)
        XCTAssertFalse(lifecycle.mayReuseProxy)
    }

    func testStaleCallbacksDoNotPromoteDisconnectedState() {
        let lifecycle = XPCConnectionLifecycle()

        lifecycle.didConnect()
        lifecycle.wasInterrupted()
        XCTAssertEqual(lifecycle.state, .disconnected)
        XCTAssertFalse(lifecycle.mayReuseProxy)
    }

    func testGenerationIncrementsForEachConnectionAttempt() {
        let lifecycle = XPCConnectionLifecycle()

        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.generation, 1)
        lifecycle.didConnect()
        lifecycle.wasInterrupted()
        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.generation, 2)
        lifecycle.wasInvalidated()
        lifecycle.resetAfterInvalidation()
        lifecycle.beginConnection()
        XCTAssertEqual(lifecycle.generation, 3)
    }
}
