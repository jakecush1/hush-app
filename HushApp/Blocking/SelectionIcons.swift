import FamilyControls
import ManagedSettings
import SwiftUI

/// A row of icons for what was picked.
///
/// The picks are opaque tokens. `Label(token)` is the only way to show them:
/// iOS draws the icon and name, and Hush never learns what they are.
struct SelectionIcons: View {
    let selection: FamilyActivitySelection

    private static let limit = 7

    var body: some View {
        let items = items
        HStack(spacing: 8) {
            ForEach(items.prefix(Self.limit), id: \.self) { item in
                icon(for: item)
                    .labelStyle(.iconOnly)
                    .frame(width: 34, height: 34)
            }

            if items.count > Self.limit {
                Text("+\(items.count - Self.limit)")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.leading, 2)
            }
        }
    }

    @ViewBuilder
    private func icon(for item: Item) -> some View {
        switch item {
        case .application(let token):
            Label(token)
        case .category(let token):
            Label(token)
        case .webDomain(let token):
            Label(token)
        }
    }

    private var items: [Item] {
        Self.ordered(selection.categoryTokens).map(Item.category)
            + Self.ordered(selection.applicationTokens).map(Item.application)
            + Self.ordered(selection.webDomainTokens).map(Item.webDomain)
    }

    /// Sets have no order and tokens can't be compared, so they are sorted by
    /// their encoded bytes. That keeps the row the same from launch to launch.
    private static func ordered<Token: Hashable & Encodable>(_ tokens: Set<Token>) -> [Token] {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return tokens
            .map { (token: $0, key: (try? encoder.encode($0)) ?? Data()) }
            .sorted { $0.key.lexicographicallyPrecedes($1.key) }
            .map(\.token)
    }

    private enum Item: Hashable {
        case application(ApplicationToken)
        case category(ActivityCategoryToken)
        case webDomain(WebDomainToken)
    }
}
