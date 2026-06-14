import SwiftUI

/// Menu-bar agent entry point. The menu lives in `MenuBarExtra`; the Settings
/// window is the standard `Settings` scene. All state flows through `AppModel`.
@main
struct RestBreakApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("RestBreak", systemImage: "heart.fill") {
            MenuContentView().environmentObject(model)
        }

        Settings {
            SettingsView().environmentObject(model)
        }
    }
}
