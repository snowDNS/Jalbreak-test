import Foundation

public enum ResourceOrigin: Equatable {
    case appOwned
    case documentPicker
}

public enum RegistrationResult: Equatable {
    case registered
    case alreadyRegistered
    case scopeStartFailed
}

public protocol SecurityScopeAccessing {
    func startAccessing(_ resourceID: String) -> Bool
    func stopAccessing(_ resourceID: String)
}

/// Pure bookkeeping layer. The access implementation is injected so tests can
/// use a mock and never invoke iOS sandbox-extension or security-scope APIs.
public final class ScopedResourceLedger {
    private let access: SecurityScopeAccessing
    private var activeResources: [String: Bool] = [:]

    public init(access: SecurityScopeAccessing) {
        self.access = access
    }

    public var registeredResourceIDs: Set<String> {
        Set(activeResources.keys)
    }

    @discardableResult
    public func register(_ resourceID: String, origin: ResourceOrigin) -> RegistrationResult {
        guard activeResources[resourceID] == nil else {
            return .alreadyRegistered
        }

        switch origin {
        case .appOwned:
            // App-owned files do not acquire an external security scope here.
            activeResources[resourceID] = false
            return .registered
        case .documentPicker:
            guard access.startAccessing(resourceID) else {
                // Failed starts are not retained and must never be stopped.
                return .scopeStartFailed
            }
            activeResources[resourceID] = true
            return .registered
        }
    }

    public func remove(_ resourceID: String) {
        guard let didStartScope = activeResources.removeValue(forKey: resourceID) else {
            return
        }
        if didStartScope {
            access.stopAccessing(resourceID)
        }
    }

    public func clear() {
        let resources = activeResources
        activeResources.removeAll()
        for (resourceID, didStartScope) in resources where didStartScope {
            access.stopAccessing(resourceID)
        }
    }
}
