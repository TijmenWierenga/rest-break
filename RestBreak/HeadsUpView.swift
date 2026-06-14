import SwiftUI
import RestCore

/// The small, non-intrusive banner shown before the takeover so you can finish
/// a thought, snooze, start early, or skip.
struct HeadsUpView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        Group {
            if case let .headsUp(exercise, remaining) = model.state {
                HStack(spacing: 14) {
                    Image(systemName: "figure.run")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Break in \(remaining.wholeSeconds)s")
                            .font(.headline)
                        Text(exercise.name)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 8)
                    if model.canSnooze {
                        Button("Snooze") { model.snooze() }
                    }
                    Button("Start") { model.startNow() }
                        .keyboardShortcut(.defaultAction)
                    Button("Skip") { model.skip() }
                }
                .padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18))
            }
        }
    }
}
