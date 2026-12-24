#if os(iOS)
import FamilyControls
import Foundation

extension BlockingModel where Selection == FamilyActivitySelection {
    /// The model the app runs: real Screen Time access, real shields, and the
    /// group saved in the shared app group where the extensions can read it.
    ///
    /// Throws when the app group isn't set up (see `Config.xcconfig`).
    public static func live(groupName: String, bundle: Bundle = .main) throws(AppGroupError) -> BlockingModel {
        BlockingModel(
            groups: BlockGroupStore(directory: try AppGroup.storageDirectory(in: bundle)),
            shield: ManagedSettingsShield(),
            authorizer: FamilyControlsAuthorization(),
            defaults: .standard,
            groupName: groupName
        )
    }
}
#endif
