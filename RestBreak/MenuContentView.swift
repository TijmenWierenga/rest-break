import SwiftUI
import AppKit
import RestCore

/// The menu-bar dropdown: status, today's progress, and the main controls.
struct MenuContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Text(statusLine)
        Text("Today: \(model.todayCount)   •   Streak: \(model.streak) day\(model.streak == 1 ? "" : "s")")

        Divider()

        Button("Take a break now") { model.takeBreakNow() }
        if model.isPaused {
            Button("Resume breaks") { model.resume() }
        } else {
            Button("Pause for today") { model.pauseForToday() }
        }

        Divider()

        SettingsLink { Text("Settings…") }
        Button("Quit RestBreak") { NSApplication.shared.terminate(nil) }
    }

    private var statusLine: String {
        switch model.state {
        case let .working(timeUntilBreak):
            return "Next break in \(timeUntilBreak.clockString)"
        case .headsUp:
            return "Break starting…"
        case let .breakActive(exercise, remaining):
            return "Break: \(exercise.name) (\(remaining.wholeSeconds)s)"
        case .pausedForToday:
            return "Paused for today"
        }
    }
}
