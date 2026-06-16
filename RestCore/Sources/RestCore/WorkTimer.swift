/// Tracks how much *active* working time has accumulated and reports when a
/// break is due. Pure and deterministic: the caller feeds it elapsed and idle
/// time each tick, so it can be driven entirely from tests without real clocks.
public struct WorkTimer {
    private let workInterval: Duration
    private let awayThreshold: Duration
    private let snoozeDuration: Duration
    private let maxSnoozes: Int

    private var accumulated: Duration = .zero
    private var snoozesUsed: Int = 0

    public init(
        workInterval: Duration,
        awayThreshold: Duration = .seconds(5 * 60),
        snoozeDuration: Duration = .seconds(5 * 60),
        maxSnoozes: Int = 2
    ) {
        self.workInterval = workInterval
        self.awayThreshold = awayThreshold
        self.snoozeDuration = snoozeDuration
        self.maxSnoozes = maxSnoozes
    }

    /// Build a timer configured from the user's settings.
    public init(settings: Settings) {
        self.init(
            workInterval: settings.workInterval,
            awayThreshold: settings.awayThreshold,
            snoozeDuration: settings.snoozeDuration,
            maxSnoozes: settings.maxSnoozes
        )
    }

    /// Add a span of active working time toward the next break.
    public mutating func advance(activeTime: Duration) {
        accumulated += activeTime
    }

    /// Advance by one real-world tick. `idle` is how long since the last user
    /// input as of now. `mediaActive` is whether the mic/camera is in use. While
    /// media is active the countdown is *held* (no accrual and no idle-reset) so
    /// a call is never interrupted and the timer resumes where it left off when
    /// the call ends — media takes precedence over idle. Otherwise: if the user
    /// has been away past the threshold the countdown resets (a long absence
    /// already counts as a break); else the elapsed time accrues toward the next
    /// break.
    public mutating func tick(elapsed: Duration, idle: Duration, mediaActive: Bool = false) {
        if mediaActive {
            return   // on a call: hold steady — no accrual, and no idle-reset either
        }
        if idle >= awayThreshold {
            accumulated = .zero
            return
        }
        accumulated += elapsed
    }

    /// True once the accumulated active time has reached the work interval.
    public var isBreakDue: Bool {
        accumulated >= workInterval
    }

    /// Active time remaining until the next break is due (never negative).
    public var remaining: Duration {
        max(.zero, workInterval - accumulated)
    }

    /// Whether the current break may still be snoozed.
    public var canSnooze: Bool {
        snoozesUsed < maxSnoozes
    }

    /// Postpone a due break by the snooze duration, if snoozes remain.
    public mutating func snooze() {
        guard canSnooze else { return }
        accumulated = max(.zero, accumulated - snoozeDuration)
        snoozesUsed += 1
    }

    /// Record that a break was taken, restarting the countdown and snoozes.
    public mutating func takeBreak() {
        accumulated = .zero
        snoozesUsed = 0
    }
}
