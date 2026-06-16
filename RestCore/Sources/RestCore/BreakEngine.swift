/// Side-effect signals the engine emits so the shell can react (play a sound,
/// log a completed break) without the engine knowing about audio or storage.
public enum BreakEvent: Equatable, Sendable {
    case headsUpStarted(Exercise)
    case breakStarted(Exercise)
    case breakCompleted(Exercise)
}

/// The observable state the shell renders.
public enum EngineState: Equatable, Sendable {
    case working(timeUntilBreak: Duration)
    case headsUp(exercise: Exercise, remaining: Duration)
    case breakActive(exercise: Exercise, remaining: Duration)
    case pausedForToday
}

/// The break lifecycle state machine: the pure heart of the app. The shell
/// drives it with `tick(elapsed:idle:mediaActive:)` on a real timer and renders `state`;
/// all timing, snooze, rotation and transition logic lives here and is tested
/// without any clocks or UI.
public struct BreakEngine {
    private let settings: Settings
    private let headsUpDuration: Duration
    private var workTimer: WorkTimer
    private var rotation: ExerciseRotation

    private enum Phase: Equatable {
        case working
        case headsUp(Exercise, remaining: Duration)
        case breakActive(Exercise, remaining: Duration)
        case paused
    }
    private var phase: Phase = .working
    /// Previous tick's media state, so we can act on the rising edge (a call
    /// *starting*) rather than the steady state.
    private var wasMediaActive = false

    public init(
        settings: Settings,
        exercises: [Exercise] = Exercise.catalog,
        headsUpDuration: Duration = .seconds(10)
    ) {
        self.settings = settings
        self.headsUpDuration = headsUpDuration
        self.workTimer = WorkTimer(settings: settings)
        // Use only enabled exercises; fall back to the full set if the user has
        // somehow disabled everything, so a break is never left without a move.
        let enabled = exercises.filter { settings.enabledExerciseIDs.contains($0.id) }
        self.rotation = ExerciseRotation(exercises: enabled.isEmpty ? exercises : enabled)
    }

    public var state: EngineState {
        switch phase {
        case .working:
            return .working(timeUntilBreak: workTimer.remaining)
        case let .headsUp(exercise, remaining):
            return .headsUp(exercise: exercise, remaining: remaining)
        case let .breakActive(exercise, remaining):
            return .breakActive(exercise: exercise, remaining: remaining)
        case .paused:
            return .pausedForToday
        }
    }

    /// Whether the current break can still be snoozed.
    public var canSnooze: Bool { workTimer.canSnooze }

    /// Advance by one real-world tick.
    @discardableResult
    public mutating func tick(elapsed: Duration, idle: Duration, mediaActive: Bool = false) -> [BreakEvent] {
        // A call/recording *starting* (rising edge) cancels a break that's
        // already showing; once it's steadily active it no longer cancels, so a
        // break the user deliberately started during a call is left alone.
        let mediaStarted = mediaActive && !wasMediaActive
        wasMediaActive = mediaActive

        switch phase {
        case .paused:
            return []

        case .working:
            workTimer.tick(elapsed: elapsed, idle: idle, mediaActive: mediaActive)
            guard !mediaActive, workTimer.isBreakDue else { return [] }
            let exercise = rotation.next() ?? Exercise.catalog[0]
            phase = .headsUp(exercise, remaining: headsUpDuration)
            return [.headsUpStarted(exercise)]

        case let .headsUp(exercise, remaining):
            if mediaStarted { return cancelBreak() }
            let next = remaining - elapsed
            guard next <= .zero else {
                phase = .headsUp(exercise, remaining: next)
                return []
            }
            phase = .breakActive(exercise, remaining: settings.breakDuration)
            return [.breakStarted(exercise)]

        case let .breakActive(exercise, remaining):
            if mediaStarted { return cancelBreak() }
            let next = remaining - elapsed
            guard next <= .zero else {
                phase = .breakActive(exercise, remaining: next)
                return []
            }
            workTimer.takeBreak()
            phase = .working
            return [.breakCompleted(exercise)]
        }
    }

    /// Abandon a showing break because a call started: reset to a fresh interval
    /// (so no overlay is slammed up the instant the call ends) and emit nothing
    /// — no sound, no log. The shell hides the window by reconciling to the new
    /// `.working` state, exactly as it does for `skip()`.
    private mutating func cancelBreak() -> [BreakEvent] {
        workTimer.takeBreak()
        phase = .working
        return []
    }

    /// Manually request a break from the working phase (the "take a break now"
    /// menu action). Shows the heads-up first, just like an automatic break, so
    /// it's never jarring and the user can start, snooze, or skip.
    @discardableResult
    public mutating func requestBreak() -> [BreakEvent] {
        guard case .working = phase else { return [] }
        let exercise = rotation.next() ?? Exercise.catalog[0]
        phase = .headsUp(exercise, remaining: headsUpDuration)
        return [.headsUpStarted(exercise)]
    }

    /// Postpone a break from the heads-up phase, if snoozes remain.
    public mutating func snooze() {
        guard case .headsUp = phase, workTimer.canSnooze else { return }
        workTimer.snooze()
        phase = .working
    }

    /// Skip the heads-up and start the break immediately.
    @discardableResult
    public mutating func startNow() -> [BreakEvent] {
        guard case let .headsUp(exercise, _) = phase else { return [] }
        phase = .breakActive(exercise, remaining: settings.breakDuration)
        return [.breakStarted(exercise)]
    }

    /// Abandon the current break (heads-up or active) without recording it.
    @discardableResult
    public mutating func skip() -> [BreakEvent] {
        switch phase {
        case .headsUp, .breakActive:
            workTimer.takeBreak()
            phase = .working
            return []
        default:
            return []
        }
    }

    /// Stop firing breaks until `resume()` is called.
    public mutating func pauseForToday() {
        phase = .paused
    }

    /// Leave the paused state and start a fresh working interval.
    public mutating func resume() {
        guard case .paused = phase else { return }
        workTimer.takeBreak()
        phase = .working
    }
}
