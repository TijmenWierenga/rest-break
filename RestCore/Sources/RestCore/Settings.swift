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
    /// Hold breaks while the mic or camera is in use (so calls/recordings are
    /// never interrupted). On by default.
    public var pauseDuringMedia: Bool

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
        soundEnabled: Bool = true,
        pauseDuringMedia: Bool = true
    ) {
        self.workInterval = workInterval.clamped(to: Self.workIntervalRange)
        self.breakDuration = breakDuration.clamped(to: Self.breakDurationRange)
        self.snoozeDuration = snoozeDuration.clamped(to: Self.snoozeDurationRange)
        self.maxSnoozes = maxSnoozes.clamped(to: Self.maxSnoozesRange)
        self.awayThreshold = awayThreshold.clamped(to: Self.awayThresholdRange)
        self.enabledExerciseIDs = enabledExerciseIDs
        self.soundEnabled = soundEnabled
        self.pauseDuringMedia = pauseDuringMedia
    }

    private enum CodingKeys: String, CodingKey {
        case workInterval, breakDuration, snoozeDuration, maxSnoozes
        case awayThreshold, enabledExerciseIDs, soundEnabled, pauseDuringMedia
    }

    /// Custom decoding so a `state.json` written before `pauseDuringMedia`
    /// existed still loads — the missing key defaults to on. Encoding stays
    /// synthesized (writes every key).
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        workInterval = try c.decode(Duration.self, forKey: .workInterval)
        breakDuration = try c.decode(Duration.self, forKey: .breakDuration)
        snoozeDuration = try c.decode(Duration.self, forKey: .snoozeDuration)
        maxSnoozes = try c.decode(Int.self, forKey: .maxSnoozes)
        awayThreshold = try c.decode(Duration.self, forKey: .awayThreshold)
        enabledExerciseIDs = try c.decode(Set<String>.self, forKey: .enabledExerciseIDs)
        soundEnabled = try c.decode(Bool.self, forKey: .soundEnabled)
        pauseDuringMedia = try c.decodeIfPresent(Bool.self, forKey: .pauseDuringMedia) ?? true
    }
}

extension Comparable {
    /// Returns the value pinned into the given closed range.
    func clamped(to range: ClosedRange<Self>) -> Self {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
