/// Hands out one exercise per break, cycling through the list in order so no
/// two consecutive breaks repeat (unless there is only one exercise).
public struct ExerciseRotation {
    private let exercises: [Exercise]
    private var index: Int = 0

    public init(exercises: [Exercise]) {
        self.exercises = exercises
    }

    /// The next exercise in the rotation, or `nil` if there are none.
    public mutating func next() -> Exercise? {
        guard !exercises.isEmpty else { return nil }
        defer { index = (index + 1) % exercises.count }
        return exercises[index]
    }
}
