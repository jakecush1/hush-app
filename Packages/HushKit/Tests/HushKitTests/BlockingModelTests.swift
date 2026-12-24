import Foundation
import Testing
@testable import HushKit

@MainActor
@Suite final class BlockingModelTests {
    private let directory = newTemporaryDirectory()
    private let defaultsName = "HushKitTests-\(UUID().uuidString)"
    private let defaults: UserDefaults
    private let store: BlockGroupStore<FakeSelection>
    private let shield = FakeShield()

    private let social = FakeSelection(apps: ["chat", "feed"], categories: ["social"], sites: ["feed.example"])
    private let games = FakeSelection(categories: ["games"])
    private let primaryStore = "hush.group.48555348-0000-4000-8000-000000000001"

    init() throws {
        defaults = try #require(UserDefaults(suiteName: defaultsName))
        store = BlockGroupStore(directory: directory)
    }

    deinit {
        try? FileManager.default.removeItem(at: directory)
        UserDefaults.standard.removePersistentDomain(forName: defaultsName)
    }

    /// A model as the app builds it at launch. Calling it again is a relaunch:
    /// same storage, same shields, same remembered approval.
    private func launch(_ authorizer: FakeAuthorizer) -> BlockingModel<FakeSelection> {
        BlockingModel(groups: store, shield: shield, authorizer: authorizer, defaults: defaults, groupName: "Distractions")
    }

    /// A model that has permission and has `social` picked.
    private func launchReadyToBlock() -> BlockingModel<FakeSelection> {
        let model = launch(FakeAuthorizer(state: .approved))
        model.updateSelection(social)
        return model
    }

    // MARK: - Launch

    @Test func aFreshInstallHasAnEmptyGroupAndNeedsPermission() {
        let model = launch(FakeAuthorizer(state: .notDetermined))

        #expect(model.group == BlockGroup(id: WellKnownGroupID.primary, name: "Distractions"))
        #expect(model.authorization == .notDetermined)
        #expect(model.needsPermission)
        #expect(!model.isBlocking)
        #expect(model.obstacle == .noPermission)
        #expect(model.storageProblem == nil)
    }

    @Test func loadsTheSavedGroup() throws {
        try store.save(BlockGroup(id: WellKnownGroupID.primary, name: "Evenings", selection: social))

        let model = launch(FakeAuthorizer(state: .approved))

        #expect(model.group.name == "Evenings")
        #expect(model.group.selection == social)
    }

    @Test func aRelaunchWhileBlockingStillShowsTheBlock() {
        launchReadyToBlock().block()

        // The system starts every launch at "not determined".
        let relaunched = launch(FakeAuthorizer(state: .notDetermined))

        #expect(relaunched.isBlocking)
        #expect(relaunched.group.selection == social)
        #expect(!relaunched.needsPermission)
    }

    @Test func aShieldThatIsUpKeepsTheUnblockScreenReachableWithoutPermission() {
        shield.shield(social, store: primaryStore)

        let model = launch(FakeAuthorizer(state: .denied))

        #expect(model.authorization == .denied)
        #expect(model.isBlocking)
        #expect(!model.needsPermission)

        model.unblock()
        #expect(model.needsPermission)
    }

    @Test func anUnreadableFileIsReportedThenReplacedByTheNextSave() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: directory.appending(path: "groups.json"))

        let model = launch(FakeAuthorizer(state: .approved))
        #expect(model.storageProblem == .couldNotLoad)
        #expect(model.group.selection.isEmpty)

        model.updateSelection(social)
        #expect(model.storageProblem == nil)
        #expect(try store.group(id: WellKnownGroupID.primary)?.selection == social)
    }

    // MARK: - Screen Time access

    @Test func approvingMovesPastOnboarding() async {
        let authorizer = FakeAuthorizer(state: .notDetermined)
        let model = launch(authorizer)

        await model.requestAuthorization()

        #expect(authorizer.requestCount == 1)
        #expect(model.authorization == .approved)
        #expect(model.authorizationFailure == nil)
        #expect(!model.needsPermission)
        #expect(!model.isRequestingAuthorization)
    }

    @Test func approvalIsRememberedAndConfirmedOnTheNextLaunch() async {
        await launch(FakeAuthorizer(state: .notDetermined)).requestAuthorization()

        let authorizer = FakeAuthorizer(state: .notDetermined)
        let relaunched = launch(authorizer)

        // Straight to the block screen, before the system has said anything.
        #expect(relaunched.authorization == .approved)
        #expect(!relaunched.needsPermission)
        #expect(authorizer.requestCount == 0)

        await relaunched.confirmAuthorization()
        #expect(authorizer.requestCount == 1)
        #expect(relaunched.authorization == .approved)
    }

    @Test func aFreshInstallIsNotAskedUntilTheUserTaps() async {
        let authorizer = FakeAuthorizer(state: .notDetermined)

        await launch(authorizer).confirmAuthorization()

        #expect(authorizer.requestCount == 0)
    }

    @Test func nothingIsConfirmedWhenTheSystemAlreadyReportsApproval() async {
        let authorizer = FakeAuthorizer(state: .approved)

        await launch(authorizer).confirmAuthorization()

        #expect(authorizer.requestCount == 0)
    }

    @Test func decliningStaysOnOnboardingWithTheReason() async {
        let authorizer = FakeAuthorizer(state: .notDetermined)
        authorizer.requestOutcome = .failure(.canceled)
        authorizer.stateAfterFailure = .denied
        let model = launch(authorizer)

        await model.requestAuthorization()

        #expect(model.authorization == .denied)
        #expect(model.authorizationFailure == .canceled)
        #expect(model.needsPermission)
    }

    @Test func approvingAfterDecliningClearsTheReason() async {
        let authorizer = FakeAuthorizer(state: .notDetermined)
        authorizer.requestOutcome = .failure(.canceled)
        let model = launch(authorizer)
        await model.requestAuthorization()
        #expect(model.authorizationFailure == .canceled)

        authorizer.requestOutcome = .success(())
        await model.requestAuthorization()

        #expect(model.authorizationFailure == nil)
        #expect(model.authorization == .approved)
    }

    @Test func decliningTheConfirmationForgetsTheApproval() async {
        await launch(FakeAuthorizer(state: .notDetermined)).requestAuthorization()

        // The user turned access off in Settings, then says no when asked again.
        let authorizer = FakeAuthorizer(state: .notDetermined)
        authorizer.requestOutcome = .failure(.canceled)
        let relaunched = launch(authorizer)
        await relaunched.confirmAuthorization()

        #expect(relaunched.authorization == .notDetermined)
        #expect(relaunched.needsPermission)
        // They didn't tap anything in Hush, so there's no error to show.
        #expect(relaunched.authorizationFailure == nil)

        // Forgotten for good: the launch after that doesn't ask without a tap.
        let later = FakeAuthorizer(state: .notDetermined)
        await launch(later).confirmAuthorization()
        #expect(later.requestCount == 0)
    }

    @Test func aConfirmationThatGetsNoAnswerKeepsTheApproval() async {
        await launch(FakeAuthorizer(state: .notDetermined)).requestAuthorization()

        // Offline, for example. The user must still be able to use the app.
        let authorizer = FakeAuthorizer(state: .notDetermined)
        authorizer.requestOutcome = .failure(.network)
        let relaunched = launch(authorizer)
        await relaunched.confirmAuthorization()

        #expect(relaunched.authorization == .approved)
        #expect(!relaunched.needsPermission)

        // And it is still remembered on the launch after that.
        #expect(launch(FakeAuthorizer(state: .notDetermined)).authorization == .approved)
    }

    @Test func turningAccessOffInSettingsIsNoticedWhileRunning() async {
        let authorizer = FakeAuthorizer(state: .approved)
        let model = launch(authorizer)
        model.updateSelection(social)
        model.block()

        shield.systemTakesEverythingDown()
        authorizer.report(.denied)
        authorizer.finishUpdates()
        await model.observeAuthorization()

        #expect(model.authorization == .denied)
        #expect(!model.isBlocking)
        #expect(model.needsPermission)
        #expect(launch(FakeAuthorizer(state: .notDetermined)).authorization == .notDetermined)
    }

    @Test func aNotDeterminedUpdateDoesNotUndoAnApproval() async {
        await launch(FakeAuthorizer(state: .notDetermined)).requestAuthorization()
        let authorizer = FakeAuthorizer(state: .notDetermined)
        let relaunched = launch(authorizer)

        // What the system reports first on every launch.
        authorizer.report(.notDetermined)
        authorizer.finishUpdates()
        await relaunched.observeAuthorization()

        #expect(relaunched.authorization == .approved)
    }

    @Test func notDeterminedAfterTheSystemReportedApprovalMeansAccessWasTakenAway() async {
        let authorizer = FakeAuthorizer(state: .approved)
        let model = launch(authorizer)
        model.updateSelection(social)
        model.block()

        shield.systemTakesEverythingDown()
        authorizer.report(.notDetermined)
        authorizer.finishUpdates()
        await model.observeAuthorization()

        #expect(model.authorization == .notDetermined)
        #expect(!model.isBlocking)
        #expect(model.needsPermission)
    }

    @Test func anApprovalReportedLaterMovesPastOnboarding() async {
        let authorizer = FakeAuthorizer(state: .notDetermined)
        let model = launch(authorizer)

        authorizer.report(.approved)
        authorizer.finishUpdates()
        await model.observeAuthorization()

        #expect(model.authorization == .approved)
        #expect(!model.needsPermission)
    }

    @Test func refreshPicksUpWhatChangedWhileTheAppWasAway() {
        let authorizer = FakeAuthorizer(state: .approved)
        let model = launch(authorizer)
        model.updateSelection(social)
        model.block()

        shield.systemTakesEverythingDown()
        authorizer.state = .denied
        model.refresh()

        #expect(model.authorization == .denied)
        #expect(!model.isBlocking)
    }

    @Test func refreshSeesAShieldPutUpByAnExtension() {
        let model = launchReadyToBlock()

        shield.shield(social, store: primaryStore)
        model.refresh()

        #expect(model.isBlocking)
    }

    // MARK: - Blocking

    @Test func choosingSavesTheSelection() throws {
        let model = launch(FakeAuthorizer(state: .approved))

        model.updateSelection(social)

        #expect(model.group.selection == social)
        #expect(try store.group(id: WellKnownGroupID.primary)?.selection == social)
        #expect(shield.calls.isEmpty)
    }

    @Test func blockShieldsTheSelectionInTheGroupsOwnStore() {
        let model = launchReadyToBlock()
        #expect(model.canBlock)

        model.block()

        #expect(model.isBlocking)
        #expect(shield.calls == [.shield(social, store: primaryStore)])
    }

    @Test func unblockTakesTheShieldDown() {
        let model = launchReadyToBlock()
        model.block()

        model.unblock()

        #expect(!model.isBlocking)
        #expect(!shield.isShielding(store: primaryStore))
        #expect(shield.calls.last == .remove(store: primaryStore))
    }

    @Test func theOneButtonTogglesTheShield() {
        let model = launchReadyToBlock()

        model.toggleBlocking()
        #expect(model.isBlocking)
        #expect(shield.isShielding(store: primaryStore))

        model.toggleBlocking()
        #expect(!model.isBlocking)
        #expect(!shield.isShielding(store: primaryStore))
    }

    @Test func nothingIsBlockedWithoutPermission() throws {
        try store.save(BlockGroup(id: WellKnownGroupID.primary, name: "Distractions", selection: social))
        let model = launch(FakeAuthorizer(state: .notDetermined))

        model.block()

        #expect(model.obstacle == .noPermission)
        #expect(!model.isBlocking)
        #expect(shield.calls.isEmpty)
    }

    @Test func nothingIsBlockedWhenNothingIsChosen() {
        let model = launch(FakeAuthorizer(state: .approved))

        model.block()

        #expect(model.obstacle == .nothingChosen)
        #expect(!model.isBlocking)
        #expect(shield.calls.isEmpty)
    }

    @Test func fiftyAppsCanBeBlockedButNotFiftyOne() {
        let model = launch(FakeAuthorizer(state: .approved))

        model.updateSelection(FakeSelection(apps: Set((1...50).map { "app\($0)" })))
        #expect(model.obstacle == nil)

        model.updateSelection(FakeSelection(apps: Set((1...51).map { "app\($0)" })))
        #expect(model.obstacle == .tooManyApps(limit: 50))
        model.block()
        #expect(!model.isBlocking)
        #expect(shield.calls.isEmpty)
    }

    @Test func fiftyOneCategoriesCannotBeBlocked() {
        let model = launch(FakeAuthorizer(state: .approved))

        model.updateSelection(FakeSelection(categories: Set((1...51).map { "category\($0)" })))

        #expect(model.obstacle == .tooManyCategories(limit: 50))
    }

    @Test func nothingIsBlockedWhenTheGroupCannotBeSaved() throws {
        // A file sits where the storage folder should go, so saving fails.
        try Data().write(to: directory)
        let model = launch(FakeAuthorizer(state: .approved))

        model.updateSelection(social)
        #expect(model.storageProblem == .couldNotSave)

        model.block()
        #expect(!model.isBlocking)
        #expect(shield.calls.isEmpty)
    }

    @Test func theShieldFollowsANewSelection() {
        let model = launchReadyToBlock()
        model.block()

        model.updateSelection(games)

        #expect(model.isBlocking)
        #expect(shield.shielded[primaryStore] == games)
    }

    @Test func choosingTheSameThingAgainDoesNothing() {
        let model = launchReadyToBlock()
        model.block()

        model.updateSelection(social)

        #expect(shield.calls == [.shield(social, store: primaryStore)])
    }

    @Test func emptyingTheSelectionTakesTheShieldDown() throws {
        let model = launchReadyToBlock()
        model.block()

        model.updateSelection(FakeSelection())

        #expect(!model.isBlocking)
        #expect(!shield.isShielding(store: primaryStore))
        #expect(try store.group(id: WellKnownGroupID.primary)?.selection.isEmpty == true)
    }
}
