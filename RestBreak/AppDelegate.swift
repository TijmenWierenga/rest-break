import AppKit

/// Configures the process as a menu-bar agent (no Dock icon, doesn't steal
/// focus on launch).
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
