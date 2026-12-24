import HushKit
import SwiftUI

/// Chooses what to show: onboarding until Hush may use Screen Time, then the
/// block screen.
struct RootView: View {
    let setup: Result<AppModel, AppGroupError>

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            switch setup {
            case .success(let model):
                MainView(model: model)
            case .failure:
                SetupProblemView()
            }
        }
        .preferredColorScheme(.dark)
        .tint(Theme.accent)
    }
}

private struct MainView: View {
    let model: AppModel
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            if model.needsPermission {
                OnboardingView(model: model)
                    .transition(.opacity)
            } else {
                BlockView(model: model)
                    .transition(.opacity)
            }
        }
        .animation(Theme.motion, value: model.needsPermission)
        .task {
            await model.start()
        }
        .onChange(of: scenePhase) { _, phase in
            // Settings may have changed while Hush was in the background.
            if phase == .active {
                model.refresh()
            }
        }
    }
}

/// Shown when the app can't reach its app group. Seeing this means the build
/// is misconfigured, so the wording is for whoever built it.
private struct SetupProblemView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "wrench.and.screwdriver")
                .font(.system(size: 40))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)

            Text("Hush isn't set up yet")
                .font(.system(.title2, design: .rounded, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)

            Text("Its shared storage isn't available. Check the app group in Config.xcconfig, run xcodegen generate, and build again.")
                .font(.callout)
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
