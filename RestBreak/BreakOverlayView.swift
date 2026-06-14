import SwiftUI
import RestCore

/// The full-screen break UI: exercise name, form cue, numbered step-by-step
/// instructions, and the countdown — all driven by the engine state on AppModel.
struct BreakOverlayView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            Color.black.opacity(0.95).ignoresSafeArea()

            if case let .breakActive(exercise, remaining) = model.state {
                VStack(spacing: 22) {
                    Text("Time to move")
                        .font(.system(size: 24, weight: .medium))
                        .foregroundStyle(.white.opacity(0.6))

                    Text(exercise.name)
                        .font(.system(size: 60, weight: .bold))
                        .foregroundStyle(.white)

                    Text(exercise.cue)
                        .font(.system(size: 21))
                        .italic()
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.75))

                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(exercise.steps.enumerated()), id: \.offset) { index, step in
                            HStack(alignment: .firstTextBaseline, spacing: 14) {
                                Text("\(index + 1)")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(.white.opacity(0.45))
                                    .frame(width: 26, alignment: .trailing)
                                Text(step)
                                    .font(.system(size: 20))
                                    .foregroundStyle(.white.opacity(0.92))
                            }
                        }
                    }
                    .frame(maxWidth: 640, alignment: .leading)
                    .padding(.vertical, 6)

                    Text("\(remaining.wholeSeconds)")
                        .font(.system(size: 84, weight: .thin))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())

                    Button("Skip") { model.skip() }
                        .buttonStyle(.plain)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.white.opacity(0.45))
                        .padding(.top, 6)
                }
                .padding(48)
            }
        }
    }
}
