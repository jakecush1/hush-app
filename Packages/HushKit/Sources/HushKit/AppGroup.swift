import Foundation

/// The app group shared by the app and its extensions.
///
/// The name is written once, in `Config.xcconfig` (`HUSH_APP_GROUP`). The build
/// copies it into every target's entitlements and Info.plist, and this type
/// reads it back from Info.plist, so Swift code never hard-codes it.
public enum AppGroup {
    /// Info.plist key that carries `HUSH_APP_GROUP`. Set for every target in project.yml.
    public static let infoPlistKey = "HushAppGroup"

    /// Folder inside the shared container where HushKit keeps its files.
    static let storageFolderName = "HushKit"

    /// The app group identifier of the running app or extension.
    public static func identifier(in bundle: Bundle = .main) throws(AppGroupError) -> String {
        try identifier(fromInfoPlistValue: bundle.object(forInfoDictionaryKey: infoPlistKey))
    }

    /// The folder that the app and its extensions all read and write.
    ///
    /// Throws `containerUnavailable` when the running target isn't signed with
    /// the app group entitlement for `identifier`.
    public static func containerURL(for identifier: String) throws(AppGroupError) -> URL {
        guard let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) else {
            throw .containerUnavailable(identifier)
        }
        return url
    }

    /// Where HushKit stores what the extensions read: a folder in the shared container.
    public static func storageDirectory(in bundle: Bundle = .main) throws(AppGroupError) -> URL {
        try containerURL(for: identifier(in: bundle))
            .appending(path: storageFolderName, directoryHint: .isDirectory)
    }

    static func identifier(fromInfoPlistValue value: Any?) throws(AppGroupError) -> String {
        guard let identifier = (value as? String)?.trimmingCharacters(in: .whitespaces),
              identifier.hasPrefix("group."),
              identifier.count > "group.".count,
              !identifier.contains("$(")
        else {
            throw .notConfigured
        }
        return identifier
    }
}

public enum AppGroupError: Error, Equatable, Sendable {
    /// Info.plist has no usable `HushAppGroup` value. Check `HUSH_APP_GROUP` in Config.xcconfig.
    case notConfigured
    /// The target isn't allowed to use this app group. Check signing and the entitlements.
    case containerUnavailable(String)
}
