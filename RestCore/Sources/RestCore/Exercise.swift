/// A single movement shown during a break. The break length governs the
/// countdown, so an exercise only carries what to do (`name`, a short `cue`,
/// and `steps`), not a duration.
public struct Exercise: Equatable, Sendable, Identifiable {
    public let id: String
    public let name: String
    /// One-line form reminder, shown as the headline cue.
    public let cue: String
    /// Ordered, step-by-step instructions for performing the movement.
    public let steps: [String]

    public init(id: String, name: String, cue: String, steps: [String]) {
        self.id = id
        self.name = name
        self.cue = cue
        self.steps = steps
    }
}
