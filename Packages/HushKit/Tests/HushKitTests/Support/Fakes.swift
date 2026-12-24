import Foundation
@testable import HushKit

/// Stands in for `FamilyActivitySelection`, which exists only on iOS.
struct FakeSelection: ActivitySelection {
    var apps: Set<String> = []
    var categories: Set<String> = []
    var sites: Set<String> = []

    var applicationCount: Int { apps.count }
    var categoryCount: Int { categories.count }
    var webDomainCount: Int { sites.count }
}

/// Stands in for ManagedSettings: remembers what each named store is shielding.
final class FakeShield: Shielding {
    enum Call: Equatable {
        case shield(FakeSelection, store: String)
        case remove(store: String)
    }

    private(set) var shielded: [String: FakeSelection] = [:]
    /// Every change, in order.
    private(set) var calls: [Call] = []

    func isShielding(store name: String) -> Bool {
        shielded[name] != nil
    }

    func shield(_ selection: FakeSelection, store name: String) {
        shielded[name] = selection
        calls.append(.shield(selection, store: name))
    }

    func removeShield(store name: String) {
        shielded[name] = nil
        calls.append(.remove(store: name))
    }

    /// What iOS does when the user turns off Screen Time access for the app.
    func systemTakesEverythingDown() {
        shielded = [:]
    }
}

/// Stands in for `AuthorizationCenter`.
@MainActor
final class FakeAuthorizer: ScreenTimeAuthorizing {
    var state: AuthorizationState
    /// What the next request does. A success makes the state approved.
    var requestOutcome: Result<Void, AuthorizationFailure> = .success(())
    /// What the system reports after a failed request, when that differs.
    var stateAfterFailure: AuthorizationState?
    private(set) var requestCount = 0

    private let stream: AsyncStream<AuthorizationState>
    private let continuation: AsyncStream<AuthorizationState>.Continuation

    init(state: AuthorizationState) {
        self.state = state
        (stream, continuation) = AsyncStream.makeStream()
    }

    func updates() -> AsyncStream<AuthorizationState> {
        stream
    }

    func requestAuthorization() async throws(AuthorizationFailure) {
        requestCount += 1
        switch requestOutcome {
        case .success:
            state = .approved
        case .failure(let failure):
            if let stateAfterFailure {
                state = stateAfterFailure
            }
            throw failure
        }
    }

    /// The system changes the state behind the app's back.
    func report(_ newState: AuthorizationState) {
        state = newState
        continuation.yield(newState)
    }

    /// Ends `updates()`, so a test can wait for everything reported so far.
    func finishUpdates() {
        continuation.finish()
    }
}

/// A folder under the system's temporary directory that doesn't exist yet.
func newTemporaryDirectory() -> URL {
    FileManager.default.temporaryDirectory
        .appending(path: "HushKitTests-\(UUID().uuidString)", directoryHint: .isDirectory)
}
