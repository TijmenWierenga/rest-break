import SwiftUI
import RestCore

/// The settings form: schedule, which exercises are in the rotation, sound, and
/// launch-at-login. Edits clamp and persist through the AppModel.
struct SettingsView: View {
    @EnvironmentObject var model: AppModel
    @State private var launchAtLogin = LoginItem.isEnabled

    var body: some View {
        Form {
            Section("Schedule") {
                Stepper("Work interval: \(model.settings.workInterval.wholeSeconds / 60) min",
                        value: workMinutes, in: 15...90, step: 5)
                Stepper("Break length: \(model.settings.breakDuration.wholeSeconds) sec",
                        value: breakSeconds, in: 60...300, step: 15)
            }

            Section("Exercises in rotation") {
                ForEach(Exercise.catalog) { exercise in
                    Toggle(exercise.name, isOn: enabled(exercise.id))
                }
            }

            Section("General") {
                VStack(alignment: .leading, spacing: 2) {
                    Toggle("Don’t interrupt during calls", isOn: pauseDuringMediaOn)
                    Text("Holds breaks while the microphone or camera is in use. No permission required.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Toggle("Play sounds", isOn: soundOn)
                Toggle("Launch at login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in LoginItem.setEnabled(on) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 400, height: 580)
    }

    private func update(_ mutate: (inout RestCore.Settings) -> Void) {
        var draft = model.settings
        mutate(&draft)
        model.applySettings(draft)
    }

    private var workMinutes: Binding<Int> {
        Binding(get: { model.settings.workInterval.wholeSeconds / 60 },
                set: { value in update { $0.workInterval = .seconds(value * 60) } })
    }

    private var breakSeconds: Binding<Int> {
        Binding(get: { model.settings.breakDuration.wholeSeconds },
                set: { value in update { $0.breakDuration = .seconds(value) } })
    }

    private var soundOn: Binding<Bool> {
        Binding(get: { model.settings.soundEnabled },
                set: { value in update { $0.soundEnabled = value } })
    }

    private var pauseDuringMediaOn: Binding<Bool> {
        Binding(get: { model.settings.pauseDuringMedia },
                set: { value in update { $0.pauseDuringMedia = value } })
    }

    private func enabled(_ id: String) -> Binding<Bool> {
        Binding(
            get: { model.settings.enabledExerciseIDs.contains(id) },
            set: { on in
                update {
                    if on { $0.enabledExerciseIDs.insert(id) }
                    else { $0.enabledExerciseIDs.remove(id) }
                }
            }
        )
    }
}
