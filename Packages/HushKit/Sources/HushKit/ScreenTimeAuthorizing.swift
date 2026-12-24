/// Whether the user has let Hush use Screen Time.
public enum AuthorizationState: Equatable, Sendable {
    /// The system hasn't said. Every launch starts here, even after the user
    /// approved, until a request has succeeded during that launch.
    case notDetermined
    case denied
    case approved
}

/// Why a request for Screen Time access failed.
public enum AuthorizationFailure: Error, Equatable, Sendable {
    /// The user said no, or backed out of Face ID or the passcode.
    case canceled
    /// Restrictions on this iPhone don't allow it.
    case restricted
    /// The iPhone has no passcode or Face ID to confirm with.
    case passcodeRequired
    /// Something else already manages Screen Time for this account.
    case conflict
    /// This Apple Account can't approve it by itself, such as a child's account.
    case invalidAccount
    /// The iPhone couldn't reach Apple.
    case network
    /// Screen Time isn't available right now.
    case unavailable
    case unknown

    /// Whether the system gave a definite no, as opposed to failing to answer.
    public var isDefinite: Bool {
        switch self {
        case .canceled, .restricted, .passcodeRequired, .conflict, .invalidAccount:
            true
        case .network, .unavailable, .unknown:
            false
        }
    }
}

/// Asks for, and reports, Screen Time access.
/// On the iPhone this is `FamilyControlsAuthorization`.
@MainActor
public protocol ScreenTimeAuthorizing {
    /// What the system reports right now.
    var state: AuthorizationState { get }

    /// The current state, then every change. The user can turn access off in
    /// Settings at any time.
    func updates() -> AsyncStream<AuthorizationState>

    /// Asks for access. The system shows its own prompt the first time, and
    /// returns without showing anything once the user has approved.
    func requestAuthorization() async throws(AuthorizationFailure)
}
