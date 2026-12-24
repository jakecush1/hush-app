#if os(iOS)
import Combine
import FamilyControls

/// Screen Time access through `AuthorizationCenter`, asked on behalf of the
/// person using this iPhone (`.individual`), not a parent for a child.
@MainActor
public final class FamilyControlsAuthorization: ScreenTimeAuthorizing {
    public init() {}

    /// Apple asks for `authorizationStatus` to be read on the main queue only,
    /// which is why this whole type is on the main actor.
    public var state: AuthorizationState {
        AuthorizationState(AuthorizationCenter.shared.authorizationStatus)
    }

    public func updates() -> AsyncStream<AuthorizationState> {
        let (stream, continuation) = AsyncStream.makeStream(of: AuthorizationState.self)
        // `@Sendable` keeps this closure off the main actor. The system may
        // publish from any thread, and a main-actor closure would trap there.
        let subscription = Subscription(
            AuthorizationCenter.shared.$authorizationStatus.sink { @Sendable status in
                continuation.yield(AuthorizationState(status))
            }
        )
        continuation.onTermination = { _ in subscription.cancel() }
        return stream
    }

    public func requestAuthorization() async throws(AuthorizationFailure) {
        do {
            try await Self.request()
        } catch {
            throw AuthorizationFailure(error)
        }
    }

    /// Not on the main actor: `AuthorizationCenter` isn't Sendable, so the
    /// call can't be made across an actor boundary.
    private nonisolated static func request() async throws {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
    }
}

/// `AnyCancellable` can be cancelled from any thread, but isn't marked Sendable.
private final class Subscription: @unchecked Sendable {
    private let cancellable: AnyCancellable

    init(_ cancellable: AnyCancellable) {
        self.cancellable = cancellable
    }

    func cancel() {
        cancellable.cancel()
    }
}

extension AuthorizationState {
    init(_ status: AuthorizationStatus) {
        switch status {
        case .approved:
            self = .approved
        case .denied:
            self = .denied
        case .notDetermined:
            self = .notDetermined
        default:
            // Newer systems add statuses (iOS 26.4 has an approval "with data
            // access"). Treated as "don't know": a request that succeeds is
            // what tells the model it is approved, not this status.
            self = .notDetermined
        }
    }
}

extension AuthorizationFailure {
    init(_ error: any Error) {
        guard let error = error as? FamilyControlsError else {
            self = .unknown
            return
        }
        switch error {
        case .authorizationCanceled:
            self = .canceled
        case .restricted:
            self = .restricted
        case .authenticationMethodUnavailable:
            self = .passcodeRequired
        case .authorizationConflict:
            self = .conflict
        case .invalidAccountType:
            self = .invalidAccount
        case .networkError:
            self = .network
        case .unavailable:
            self = .unavailable
        default:
            self = .unknown
        }
    }
}
#endif
