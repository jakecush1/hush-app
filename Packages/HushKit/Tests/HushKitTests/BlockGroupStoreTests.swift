import Foundation
import Testing
@testable import HushKit

@Suite final class BlockGroupStoreTests {
    private let directory = newTemporaryDirectory()
    private var store: BlockGroupStore<FakeSelection> { BlockGroupStore(directory: directory) }
    private var fileURL: URL { directory.appending(path: "groups.json") }

    private let social = BlockGroup(name: "Social", selection: FakeSelection(apps: ["chat", "feed"], categories: ["social"]))
    private let games = BlockGroup(name: "Games", selection: FakeSelection(categories: ["games"]))

    deinit {
        try? FileManager.default.removeItem(at: directory)
    }

    @Test func startsEmpty() throws {
        #expect(try store.loadAll().isEmpty)
        #expect(try store.group(id: social.id) == nil)
    }

    @Test func savesAndLoadsGroupsInTheOrderTheyWereAdded() throws {
        try store.save(social)
        try store.save(games)

        #expect(try store.loadAll() == [social, games])
        #expect(try store.group(id: games.id) == games)
    }

    @Test func savingAGroupAgainReplacesItInPlace() throws {
        try store.save(social)
        try store.save(games)

        var changed = social
        changed.name = "Evenings"
        changed.selection.sites = ["feed.example"]
        try store.save(changed)

        #expect(try store.loadAll() == [changed, games])
    }

    @Test func deletesOnlyTheGroupAskedFor() throws {
        try store.save(social)
        try store.save(games)

        try store.delete(id: social.id)
        try store.delete(id: UUID()) // not there: nothing happens

        #expect(try store.loadAll() == [games])
    }

    /// The app writes and an extension reads, each with its own store value.
    @Test func anotherStoreOnTheSameFolderReadsWhatWasSaved() throws {
        try store.save(social)

        let extensionStore = BlockGroupStore<FakeSelection>(directory: directory)
        #expect(try extensionStore.loadAll() == [social])
    }

    @Test func writesVersionedJSON() throws {
        try store.save(social)

        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: fileURL))
        let file = try #require(object as? [String: Any])
        #expect(file["version"] as? Int == 1)
        #expect((file["groups"] as? [Any])?.count == 1)
    }

    @Test func anUnreadableFileThrowsOnLoadAndIsReplacedByTheNextSave() throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not json".utf8).write(to: fileURL)

        #expect(throws: (any Error).self) { try self.store.loadAll() }

        try store.save(games)
        #expect(try store.loadAll() == [games])
    }

    @Test func savingFailsWhenTheFolderCannotBeCreated() throws {
        // A file sits where the folder should go.
        try Data().write(to: directory)

        #expect(throws: (any Error).self) { try self.store.save(self.social) }
    }
}
