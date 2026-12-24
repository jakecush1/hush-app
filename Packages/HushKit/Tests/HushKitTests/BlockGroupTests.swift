import Foundation
import Testing
@testable import HushKit

@Suite struct ActivitySelectionTests {
    @Test func aNewSelectionIsEmpty() {
        #expect(FakeSelection().isEmpty)
        #expect(FakeSelection().summary == nil)
    }

    @Test func anythingChosenMakesItNotEmpty() {
        #expect(!FakeSelection(apps: ["chat"]).isEmpty)
        #expect(!FakeSelection(categories: ["social"]).isEmpty)
        #expect(!FakeSelection(sites: ["feed.example"]).isEmpty)
    }

    @Test func theSummaryCountsEachKindAndSkipsTheEmptyOnes() {
        #expect(FakeSelection(apps: ["chat"]).summary == "1 app")
        #expect(FakeSelection(apps: ["chat", "feed"], sites: ["feed.example"]).summary == "2 apps · 1 website")
        #expect(FakeSelection(categories: ["social", "games"]).summary == "2 categories")
        #expect(
            FakeSelection(apps: ["a", "b", "c"], categories: ["social"], sites: ["x.example", "y.example"]).summary
                == "3 apps · 1 category · 2 websites"
        )
    }
}

@Suite struct BlockGroupTests {
    @Test func aNewGroupIsEmpty() {
        let group = BlockGroup<FakeSelection>(name: "Social")
        #expect(group.name == "Social")
        #expect(group.selection.isEmpty)
    }

    @Test func eachGroupGetsItsOwnShieldStore() {
        let social = BlockGroup<FakeSelection>(name: "Social")
        let games = BlockGroup<FakeSelection>(name: "Games")
        #expect(social.shieldStoreName != games.shieldStoreName)
    }

    @Test func theShieldStoreNameComesFromTheIdAlone() throws {
        let id = try #require(UUID(uuidString: "0B8F4C1E-6A0D-4B52-9C36-0E2A3D9F7A11"))
        var group = BlockGroup<FakeSelection>(id: id, name: "Social")
        #expect(group.shieldStoreName == "hush.group.0b8f4c1e-6a0d-4b52-9c36-0e2a3d9f7a11")

        // Renaming or re-picking must not move the shield to another store.
        group.name = "Evenings"
        group.selection = FakeSelection(apps: ["chat"])
        #expect(group.shieldStoreName == "hush.group.0b8f4c1e-6a0d-4b52-9c36-0e2a3d9f7a11")
    }

    @Test func thePrimaryGroupIdNeverChanges() {
        // Changing this would strand a shield under the old store name.
        #expect(WellKnownGroupID.primary.uuidString == "48555348-0000-4000-8000-000000000001")
    }

    @Test func survivesEncodingAndDecoding() throws {
        let group = BlockGroup(name: "Social", selection: FakeSelection(apps: ["chat"], categories: ["social"]))
        let decoded = try JSONDecoder().decode(BlockGroup<FakeSelection>.self, from: JSONEncoder().encode(group))
        #expect(decoded == group)
    }
}
