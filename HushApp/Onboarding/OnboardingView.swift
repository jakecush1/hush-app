import HushKit
import SwiftUI

/// Explains why Hush needs Screen Time access, then asks for it.
struct OnboardingView: View {
    let model: AppModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                header
                reasons
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.top, 56)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            footer
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 14) {
            Image(systemName: "moon.zzz.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)

            Text("Put your distractions to sleep.")
                .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            Text("Hush blocks the apps and websites you choose, until you say otherwise.")
                .font(.body)
                .foregroundStyle(Theme.textSecondary)
        }
    }

    private var reasons: some View {
        VStack(alignment: .leading, spacing: 22) {
            Reason(
                symbol: "hourglass",
                title: "It works through Screen Time",
                detail: "Screen Time is the part of iOS that can block an app. Hush needs your permission to use it."
            )
            Reason(
                symbol: "eye.slash",
                title: "Your choices stay private",
                detail: "Hush can't see which apps you pick or what you do in them."
            )
            Reason(
                symbol: "hand.raised",
                title: "You stay in charge",
                detail: "You can turn access off in Settings whenever you like."
            )
        }
    }

    private var footer: some View {
        VStack(spacing: 12) {
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(Theme.textPrimary)
                    .multilineTextAlignment(.center)
                    .transition(.opacity)
            }

            Button("Allow Screen Time access") {
                Task {
                    await model.requestAuthorization()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            .disabled(model.isRequestingAuthorization)

            Text("Your iPhone will ask you to confirm.")
                .font(.footnote)
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.horizontal, 28)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(Theme.background)
        .animation(Theme.motion, value: note)
    }

    /// Why the last try didn't work, or that access is switched off.
    private var note: String? {
        if let failure = model.authorizationFailure {
            return failure.message
        }
        if model.authorization == .denied {
            return "Screen Time access is off for Hush. Allow it here, or in Settings under Screen Time."
        }
        return nil
    }
}

private struct Reason: View {
    let symbol: String
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: symbol)
                .font(.title3)
                .foregroundStyle(Theme.accent)
                .frame(width: 28)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private extension AuthorizationFailure {
    var message: String {
        switch self {
        case .canceled:
            "No problem. Hush can't block anything until you allow this."
        case .restricted:
            "Screen Time is restricted on this iPhone, so Hush can't be given access."
        case .passcodeRequired:
            "Set a passcode on this iPhone first, then try again."
        case .conflict:
            "Something else already manages Screen Time on this iPhone."
        case .invalidAccount:
            "This Apple Account can't approve Screen Time access by itself."
        case .network:
            "Couldn't reach Apple. Check your connection and try again."
        case .unavailable:
            "Screen Time isn't available right now. Try again in a moment."
        case .unknown:
            "That didn't work. Try again."
        }
    }
}
