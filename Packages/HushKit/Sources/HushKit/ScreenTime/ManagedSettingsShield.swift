#if os(iOS)
import FamilyControls
import ManagedSettings

/// The real shield: a named `ManagedSettingsStore` per block group.
///
/// Safe to use from the app and from the extensions. What a store holds
/// outlives the process that set it, so a shield stays up until it is removed.
public struct ManagedSettingsShield: Shielding {
    public init() {}

    public func isShielding(store name: String) -> Bool {
        let shield = store(name).shield
        return !(shield.applications ?? []).isEmpty
            || shield.applicationCategories != nil
            || !(shield.webDomains ?? []).isEmpty
            || shield.webDomainCategories != nil
    }

    public func shield(_ selection: FamilyActivitySelection, store name: String) {
        let store = store(name)
        let categories = selection.categoryTokens

        // `nil` means "no shield of this kind", so empty sets are stored as nil.
        store.shield.applications = selection.applicationTokens.isEmpty ? nil : selection.applicationTokens
        store.shield.webDomains = selection.webDomainTokens.isEmpty ? nil : selection.webDomainTokens
        // A category covers its apps and its websites.
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories)
        store.shield.webDomainCategories = categories.isEmpty ? nil : .specific(categories)
    }

    public func removeShield(store name: String) {
        store(name).clearAllSettings()
    }

    private func store(_ name: String) -> ManagedSettingsStore {
        ManagedSettingsStore(named: ManagedSettingsStore.Name(name))
    }
}
#endif
