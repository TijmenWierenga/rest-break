import ServiceManagement

/// Thin wrapper over `SMAppService` for the "launch at login" toggle. Note this
/// only registers reliably when the app runs from a stable location such as
/// /Applications.
enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("RestBreak: launch-at-login change failed: \(error.localizedDescription)")
        }
    }
}
