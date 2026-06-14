/// User-configurable knobs for the break schedule. All values are clamped to
/// sane ranges on construction so the UI (or a corrupt saved file) can never
/// produce a nonsensical schedule.
public struct Settings: Equatable, Codable, Sendable {
    public var workInterval: Duration
    public var breakDuration: Duration
    public var snoozeDuration: Duration
    public var maxSnoozes: Int
    public var awayThreshold: Duration
    public var enabledExerciseIDs: Set<String>
    public var soundEnabled: Bool

    public static let workIntervalRange = Duration.seconds(15 * 60)...Duration.seconds(90 * 60)
    public static let breakDurationRange = Duration.seconds(60)...Duration.seconds(10 * 60)
    public static let snoozeDurationRange = Duration.seconds(60)...Duration.seconds(15 * 60)
    public static let maxSnoozesRange = 0...5
    public static let awayThresholdRange = Duration.seconds(60)...Duration.seconds(30 * 60)

    public init(
        workInterval: Duration = .seconds(30 * 60),
        breakDuration: Duration = .seconds(3 * 60),
        snoozeDuration: Duration = .seconds(5 * 60),
        maxSnoozes: Int = 2,
        awayThreshold: Duration = .seconds(5 * 60),
        enabledExerciseIDs: Set<String> = Set(Exercise.catalog.map(\.id)),
        soundEnabled: Bool = true
    ) {
        self.workInterval = workInterval.clamped(to: Self.workIntervalRange)
        self.breakDuration = breakDuration.clamped(to: Self.breakDurationRange)
        self.snoozeDuration = snoozeDuration.clamped(to: Self.snoozeDurationRange)
        self.maxSnoozes = maxSnoozes.clamped(to: Self.maxSnoozesRange)
        self.awayThreshold = awayThreshold.clamped(to: Self.awayThresholdRange)
        self.enabledExerciseIDs = enabledExerciseIDs
        self.soundEnabled = soundEnabled
    }
}

extension Comparable {
    /// Returns the value pinned into the given closed range.
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
