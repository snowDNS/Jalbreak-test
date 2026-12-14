import Foundation

public enum XPCConnectionState: Equatable {
    case disconnected
    case connecting
    case connected
    case interrupted
    case invalidated
}

/// A pure state model for cached-connection bookkeeping.
/// It deliberately contains no NSXPCConnection or private-service calls.
public final class XPCConnectionLifecycle {
    public private(set) var state: XPCConnectionState = .disconnected
    public private(set) var generation: UInt64 = 0

    public init() {}

    public var mayReuseProxy: Bool {
        state == .connected
    }

    public func beginConnection() {
        guard state == .disconnected || state == .interrupted else { return }
        generation &+= 1
        state = .connecting
    }

    public func didConnect() {
        guard state == .connecting else { return }
        state = .connected
    }

    public func wasInterrupted() {
        guard state == .connected else { return }
        state = .interrupted
    }

    public func wasInvalidated() {
        guard state != .disconnected else { return }
        state = .invalidated
    }

    public func proxyFailed() {
        guard state == .connected || state == .interrupted else { return }
        state = .invalidated
    }

    public func resetAfterInvalidation() {
        guard state == .invalidated else { return }
        state = .disconnected
    }
}
