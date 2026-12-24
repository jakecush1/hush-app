import DeviceActivity
import ExtensionKit
import SwiftUI

/// Draws screen time inside the app. Usage numbers never leave this process,
/// so the app embeds this view instead of reading the data itself.
///
/// M0 stub: one report with the total screen time. M7 turns it into charts.
@main
struct ActivityReportExtension: DeviceActivityReportExtension {
    var body: some DeviceActivityReportScene {
        TotalActivityReport { total in
            TotalActivityView(total: total)
        }
    }
}

extension DeviceActivityReport.Context {
    /// The app asks for this report with `DeviceActivityReport(.totalActivity)`.
    static let totalActivity = Self("Total Activity")
}

/// `nonisolated` matters here. `DeviceActivityReportScene` refines a
/// main-actor protocol, so Swift would otherwise put this whole type on the
/// main actor, while the scene's own requirements are not isolated. Swift 6
/// rejects that mismatch. Staying off the main actor also keeps the number
/// crunching in `makeConfiguration` away from the UI.
nonisolated struct TotalActivityReport: DeviceActivityReportScene {
    let context: DeviceActivityReport.Context = .totalActivity
    let content: (String) -> TotalActivityView

    func makeConfiguration(representing data: DeviceActivityResults<DeviceActivityData>) async -> String {
        var total: TimeInterval = 0
        for await device in data {
            for await segment in device.activitySegments {
                total += segment.totalActivityDuration
            }
        }

        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.zeroFormattingBehavior = .dropLeading
        return formatter.string(from: total) ?? "0m"
    }
}

struct TotalActivityView: View {
    let total: String

    /// The scene builds this view from a closure that is not on the main
    /// actor, so the initializer can't be either.
    nonisolated init(total: String) {
        self.total = total
    }

    var body: some View {
        Text(total)
            .font(.system(.title, design: .rounded, weight: .semibold))
    }
}
