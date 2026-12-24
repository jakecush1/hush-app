import SwiftUI

/// Hush's look: dark first, muted colours, one accent.
enum Theme {
    /// Deep ink behind everything.
    static let background = Color(red: 0.055, green: 0.063, blue: 0.086)
    /// Cards and controls that sit on the background.
    static let surface = Color(red: 0.094, green: 0.106, blue: 0.141)
    /// Thin outlines on surfaces.
    static let hairline = Color.white.opacity(0.08)
    /// The one accent: a soft ember, after the fox.
    static let accent = Color(red: 0.914, green: 0.627, blue: 0.431)

    static let textPrimary = Color(red: 0.925, green: 0.925, blue: 0.941)
    static let textSecondary = Color(red: 0.604, green: 0.624, blue: 0.690)

    /// Soft motion: one curve for every state change.
    static let motion = Animation.easeInOut(duration: 0.35)

    /// Corners of cards and buttons.
    static let cornerRadius: CGFloat = 18
}
