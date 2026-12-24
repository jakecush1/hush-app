import SwiftUI

/// The one filled button on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HushButtonBody(configuration: configuration, fill: Theme.accent, text: Theme.background, outlined: false)
    }
}

/// A quieter button for the way back, such as Unblock.
struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        HushButtonBody(configuration: configuration, fill: Theme.surface, text: Theme.textPrimary, outlined: true)
    }
}

private struct HushButtonBody: View {
    let configuration: ButtonStyleConfiguration
    let fill: Color
    let text: Color
    let outlined: Bool

    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        configuration.label
            .font(.system(.headline, design: .rounded))
            .foregroundStyle(text)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(fill, in: shape)
            .overlay {
                if outlined {
                    shape.strokeBorder(Theme.hairline)
                }
            }
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
            .contentShape(shape)
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
    }
}
