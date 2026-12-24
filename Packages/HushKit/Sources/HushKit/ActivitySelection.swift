/// What the user chose to block: apps, whole categories of apps, and websites.
///
/// On the iPhone this is Apple's `FamilyActivitySelection`. That type exists
/// only on iOS, and what it holds are opaque tokens: Hush never learns which
/// apps were picked. HushKit's logic is written against this protocol instead,
/// so `swift test` can run it on the Mac with a stand-in.
public protocol ActivitySelection: Codable, Equatable {
    /// A selection with nothing in it.
    init()

    /// Apps picked one by one.
    var applicationCount: Int { get }
    /// Whole categories, such as Social or Games.
    var categoryCount: Int { get }
    /// Websites picked one by one.
    var webDomainCount: Int { get }
}

extension ActivitySelection {
    public var isEmpty: Bool {
        applicationCount == 0 && categoryCount == 0 && webDomainCount == 0
    }

    /// A short description such as "3 apps · 1 category · 2 websites".
    /// Nil when nothing is chosen.
    public var summary: String? {
        let parts = [
            Self.count(applicationCount, "app", "apps"),
            Self.count(categoryCount, "category", "categories"),
            Self.count(webDomainCount, "website", "websites"),
        ].compactMap(\.self)
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func count(_ count: Int, _ one: String, _ many: String) -> String? {
        switch count {
        case ...0: nil
        case 1: "1 \(one)"
        default: "\(count) \(many)"
        }
    }
}
