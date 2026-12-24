import HushKit
import SwiftUI

/// M0 placeholder: proves the app installs and can reach the shared app group.
struct RootView: View {
    private let storage = Result { try AppGroup.storageDirectory() }

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Theme.accent)
                    .accessibilityHidden(true)

                Text("Hush")
                    .font(.system(.largeTitle, design: .rounded, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)

                Text(storageStatus)
                    .font(.footnote)
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(32)
        }
    }

    private var storageStatus: String {
        switch storage {
        case .success:
            "Shared storage is ready."
        case .failure:
            "Shared storage isn't set up. Check the app group in Config.xcconfig."
        }
    }
}
