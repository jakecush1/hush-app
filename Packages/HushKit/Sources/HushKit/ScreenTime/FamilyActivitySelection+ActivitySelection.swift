#if os(iOS)
import FamilyControls

/// Apple's selection type is what the picker fills in and what gets saved.
/// Its tokens are opaque: they can be counted, stored, shielded and drawn with
/// `Label(token)`, but never read.
extension FamilyActivitySelection: ActivitySelection {
    public var applicationCount: Int { applicationTokens.count }
    public var categoryCount: Int { categoryTokens.count }
    public var webDomainCount: Int { webDomainTokens.count }
}
#endif
