/// Puts the system block screen over a selection and takes it down again.
///
/// On the iPhone this is `ManagedSettingsShield`. Stores are named, one per
/// block group, so groups go up and come down independently.
public protocol Shielding<Selection> {
    associatedtype Selection: ActivitySelection

    /// Whether the store is covering anything right now.
    func isShielding(store name: String) -> Bool

    /// Covers everything in `selection`, replacing whatever the store covered before.
    func shield(_ selection: Selection, store name: String)

    /// Takes the store's shield down.
    func removeShield(store name: String)
}

/// How much an app may shield at once, from Apple's ManagedSettings documentation.
public enum ShieldLimit {
    /// Apps picked one by one. Apps blocked through a category don't count.
    public static let applications = 50
    /// Whole categories.
    public static let categories = 50
}
