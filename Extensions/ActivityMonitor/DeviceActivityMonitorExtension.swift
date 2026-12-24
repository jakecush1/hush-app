import DeviceActivity

/// Runs in the background when a schedule starts or ends, a limit is hit, or a
/// temporary unlock runs out.
///
/// M0 stub: it exists so the target builds and installs. M2 makes it set and
/// lift shields. Keep it small: this process gets very little memory and time.
final class DeviceActivityMonitorExtension: DeviceActivityMonitor {
    override func intervalDidStart(for activity: DeviceActivityName) {
        super.intervalDidStart(for: activity)
    }

    override func intervalDidEnd(for activity: DeviceActivityName) {
        super.intervalDidEnd(for: activity)
    }
}
