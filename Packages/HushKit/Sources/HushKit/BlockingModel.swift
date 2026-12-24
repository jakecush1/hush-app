import Foundation
import Observation

/// What stops Hush from putting the shield up right now.
public enum BlockObstacle: Equatable, Sendable {
    /// Hush hasn't been given Screen Time access.
    case noPermission
    /// The group has nothing in it.
    case nothingChosen
    /// More apps were picked one by one than iOS shields at once.
    case tooManyApps(limit: Int)
    /// More categories were picked than iOS shields at once.
    case tooManyCategories(limit: Int)
}

/// Something that went wrong with the saved group.
public enum StorageProblem: Equatable, Sendable {
    case couldNotLoad
    case couldNotSave
}

/// The state behind Hush's first screens: Screen Time access, one block group,
/// and whether that group's shield is up.
///
/// It is generic over the selection type so the tests can drive it on the Mac.
/// The app uses `BlockingModel<FamilyActivitySelection>.live(groupName:)`.
@MainActor
@Observable
public final class BlockingModel<Selection: ActivitySelection> {
    /// The best knowledge of whether Hush may use Screen Time.
    public private(set) var authorization: AuthorizationState
    /// Why the last request the user made failed. Cleared by the next request.
    public private(set) var authorizationFailure: AuthorizationFailure?
    /// True while the system's prompt is up.
    public private(set) var isRequestingAuthorization = false
    /// The one group this milestone blocks.
    public private(set) var group: BlockGroup<Selection>
    /// Whether the group's shield is up.
    public private(set) var isBlocking: Bool
    /// Set when the group couldn't be read or saved.
    public private(set) var storageProblem: StorageProblem?

    private let groups: BlockGroupStore<Selection>
    private let shield: any Shielding<Selection>
    private let authorizer: any ScreenTimeAuthorizing
    private let defaults: UserDefaults
    /// Whether the system itself has reported "approved" since this launch.
    @ObservationIgnored private var systemHasReportedApproval = false

    /// Loads the saved group and reads back whether its shield is up, so the
    /// first frame the app draws is already right.
    ///
    /// - Parameters:
    ///   - defaults: Where the model remembers that the user approved access.
    ///   - groupName: The name the group gets when none has been saved yet.
    public init(
        groups: BlockGroupStore<Selection>,
        shield: any Shielding<Selection>,
        authorizer: any ScreenTimeAuthorizing,
        defaults: UserDefaults,
        groupName: String
    ) {
        self.groups = groups
        self.shield = shield
        self.authorizer = authorizer
        self.defaults = defaults

        let saved: BlockGroup<Selection>?
        do {
            saved = try groups.group(id: WellKnownGroupID.primary)
        } catch {
            saved = nil
            storageProblem = .couldNotLoad
        }
        let group = saved ?? BlockGroup(id: WellKnownGroupID.primary, name: groupName)
        self.group = group
        isBlocking = shield.isShielding(store: group.shieldStoreName)

        switch authorizer.state {
        case .approved:
            authorization = .approved
            systemHasReportedApproval = true
        case .denied:
            authorization = .denied
        case .notDetermined:
            // The system reports "not determined" at the start of every
            // launch, so go by what the user decided last time.
            authorization = defaults.bool(forKey: Self.approvalKey) ? .approved : .notDetermined
        }
        defaults.set(authorization == .approved, forKey: Self.approvalKey)
    }

    // MARK: - Screen Time access

    /// True until the user has let Hush use Screen Time. While a shield is up
    /// it stays false whatever the system reports, so the way to take the
    /// shield down is never hidden.
    public var needsPermission: Bool {
        authorization != .approved && !isBlocking
    }

    /// Call once, when the first screen appears. It keeps running, following
    /// changes to Screen Time access, until its task is cancelled.
    public func start() async {
        await confirmAuthorization()
        await observeAuthorization()
    }

    /// Asks for Screen Time access. The system shows its own prompt, then
    /// Face ID or the passcode.
    public func requestAuthorization() async {
        guard !isRequestingAuthorization else { return }
        isRequestingAuthorization = true
        defer { isRequestingAuthorization = false }
        authorizationFailure = await requestFromSystem()
    }

    /// Call when the app comes back to the foreground. Settings, or one of
    /// the extensions, may have changed things while it was away.
    public func refresh() {
        noteSystemState(authorizer.state)
        isBlocking = shield.isShielding(store: group.shieldStoreName)
    }

    /// Confirms an approval remembered from an earlier launch.
    ///
    /// The system only reports "approved" after a request has succeeded in
    /// the current launch. Asking again shows nothing when the user has
    /// already approved, and shows the prompt again if they have since turned
    /// access off.
    func confirmAuthorization() async {
        guard authorization == .approved, authorizer.state != .approved else { return }
        _ = await requestFromSystem()
    }

    func observeAuthorization() async {
        for await state in authorizer.updates() {
            noteSystemState(state)
        }
    }

    private func requestFromSystem() async -> AuthorizationFailure? {
        do {
            try await authorizer.requestAuthorization()
            approve()
            return nil
        } catch {
            // When the system couldn't answer (no network, say), what is
            // already known still stands. A definite no replaces it.
            if error.isDefinite {
                loseApproval(becoming: authorizer.state == .denied ? .denied : .notDetermined)
            }
            return error
        }
    }

    /// Takes in what the system reports, whether read or observed.
    private func noteSystemState(_ state: AuthorizationState) {
        switch state {
        case .approved:
            systemHasReportedApproval = true
            approve()
        case .denied:
            loseApproval(becoming: .denied)
        case .notDetermined:
            // Every launch starts as "not determined", so by itself it says
            // nothing about what the user decided. Once the system has
            // reported approval in this launch, though, going back to "not
            // determined" means access was taken away.
            if systemHasReportedApproval {
                loseApproval(becoming: .notDetermined)
            }
        }
    }

    private func approve() {
        authorization = .approved
        authorizationFailure = nil
        defaults.set(true, forKey: Self.approvalKey)
    }

    private func loseApproval(becoming state: AuthorizationState) {
        authorization = state
        systemHasReportedApproval = false
        defaults.set(false, forKey: Self.approvalKey)
        // Turning access off takes Hush's shields down with it.
        isBlocking = shield.isShielding(store: group.shieldStoreName)
    }

    private static var approvalKey: String { "hush.screenTimeApproved" }

    // MARK: - Blocking

    /// What stops the shield from going up right now, if anything.
    public var obstacle: BlockObstacle? {
        if authorization != .approved {
            return .noPermission
        }
        let selection = group.selection
        if selection.isEmpty {
            return .nothingChosen
        }
        if selection.applicationCount > ShieldLimit.applications {
            return .tooManyApps(limit: ShieldLimit.applications)
        }
        if selection.categoryCount > ShieldLimit.categories {
            return .tooManyCategories(limit: ShieldLimit.categories)
        }
        return nil
    }

    public var canBlock: Bool {
        obstacle == nil
    }

    /// Replaces what the group blocks and saves it. If the shield is up it
    /// follows the new selection, and comes down when nothing is left.
    public func updateSelection(_ selection: Selection) {
        guard selection != group.selection else { return }
        group.selection = selection
        let isSaved = save()

        guard isBlocking else { return }
        if selection.isEmpty {
            unblock()
        } else if isSaved, canBlock {
            shield.shield(selection, store: group.shieldStoreName)
        }
    }

    /// Puts the shield up over everything in the group.
    public func block() {
        // Saved first, so what is blocked can always be read back and lifted.
        guard canBlock, save() else { return }
        shield.shield(group.selection, store: group.shieldStoreName)
        isBlocking = true
    }

    /// Takes the shield down.
    public func unblock() {
        shield.removeShield(store: group.shieldStoreName)
        isBlocking = false
    }

    public func toggleBlocking() {
        if isBlocking {
            unblock()
        } else {
            block()
        }
    }

    @discardableResult
    private func save() -> Bool {
        do {
            try groups.save(group)
            storageProblem = nil
            return true
        } catch {
            storageProblem = .couldNotSave
            return false
        }
    }
}
