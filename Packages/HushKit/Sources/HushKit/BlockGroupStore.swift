import Foundation

/// Saves block groups as one small JSON file. In the app and its extensions
/// the file lives in the app group container (`AppGroup.storageDirectory()`):
/// the app writes it and the extensions read it.
public struct BlockGroupStore<Selection: ActivitySelection>: Sendable {
    private let fileURL: URL

    /// - Parameter directory: The folder to keep the file in. Created on the first save.
    public init(directory: URL) {
        fileURL = directory.appending(path: "groups.json", directoryHint: .notDirectory)
    }

    /// Every saved group, in the order they were first saved.
    /// Empty when nothing has been saved yet. Throws when the file can't be read.
    public func loadAll() throws -> [BlockGroup<Selection>] {
        let data: Data
        do {
            data = try Data(contentsOf: fileURL)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            return []
        }
        return try JSONDecoder().decode(File.self, from: data).groups
    }

    /// The saved group with this id, if there is one.
    public func group(id: UUID) throws -> BlockGroup<Selection>? {
        try loadAll().first { $0.id == id }
    }

    /// Adds the group, or replaces the saved group that has the same id.
    public func save(_ group: BlockGroup<Selection>) throws {
        // A file that can't be read can't be repaired either, so it is replaced.
        var groups = (try? loadAll()) ?? []
        if let index = groups.firstIndex(where: { $0.id == group.id }) {
            groups[index] = group
        } else {
            groups.append(group)
        }
        try write(groups)
    }

    /// Removes the group with this id. Does nothing when there is none.
    public func delete(id: UUID) throws {
        var groups = try loadAll()
        groups.removeAll { $0.id == id }
        try write(groups)
    }

    private func write(_ groups: [BlockGroup<Selection>]) throws {
        try FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(File(version: Self.currentVersion, groups: groups))
        // Atomic, so an extension never reads half a file. Readable from the
        // first unlock on, so the monitor can read it while the phone is locked.
        try data.write(to: fileURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }

    /// Bump when the file's shape changes in a way old code can't read.
    private static var currentVersion: Int { 1 }

    private struct File: Codable {
        var version: Int
        var groups: [BlockGroup<Selection>]
    }
}
