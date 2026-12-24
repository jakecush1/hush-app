import FamilyControls
import HushKit
import SwiftUI

/// The model the whole app shares, with Apple's selection type filled in.
typealias AppModel = BlockingModel<FamilyActivitySelection>

@main
struct HushApp: App {
    @State private var setup = HushApp.makeModel()

    var body: some Scene {
        WindowGroup {
            RootView(setup: setup)
        }
    }

    /// Fails only when the shared app group isn't set up. That is a signing or
    /// configuration mistake, not something the person using the app can fix.
    private static func makeModel() -> Result<AppModel, AppGroupError> {
        do {
            return .success(try AppModel.live(groupName: "Distractions"))
        } catch {
            return .failure(error)
        }
    }
}
