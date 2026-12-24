import Foundation

/// A named set of apps, categories and websites that are blocked together.
public struct BlockGroup<Selection: ActivitySelection>: Codable, Equatable, Identifiable {
    public let id: UUID
    public var name: String
    public var selection: Selection

    public init(id: UUID = UUID(), name: String, selection: Selection = Selection()) {
        self.id = id
        self.name = name
        self.selection = selection
    }

    /// Name of this group's own `ManagedSettingsStore`. Each group has its own
    /// store, so lifting one group's shield never touches another's.
    public var shieldStoreName: String {
        "hush.group.\(id.uuidString.lowercased())"
    }
}

extension BlockGroup: Sendable where Selection: Sendable {}

/// Group ids that are the same on every install.
public enum WellKnownGroupID {
    /// The group every install starts with.
    ///
    /// Its id is fixed, so the name of its shield store is fixed too. Even if
    /// the saved groups are lost, the app still knows which store to clear, so
    /// a shield can't be left up with no way to lift it.
    public static let primary = UUID(uuidString: "48555348-0000-4000-8000-000000000001")!
}
