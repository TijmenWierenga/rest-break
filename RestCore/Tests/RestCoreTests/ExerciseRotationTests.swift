import Testing
@testable import RestCore

@Suite("ExerciseRotation")
struct ExerciseRotationTests {
    private let a = Exercise(id: "a", name: "Air squats", cue: "", steps: ["one", "two"])
    private let b = Exercise(id: "b", name: "Walking lunges", cue: "", steps: ["one", "two"])
    private let c = Exercise(id: "c", name: "Calf raises", cue: "", steps: ["one", "two"])

    @Test("rotates through exercises in order, wrapping without immediate repeats")
    func rotatesInOrder() {
        var rotation = ExerciseRotation(exercises: [a, b, c])

        #expect(rotation.next() == a)
        #expect(rotation.next() == b)
        #expect(rotation.next() == c)
        #expect(rotation.next() == a)   // wraps back to the start
    }

    @Test("a single exercise repeats since it is the only option")
    func singleExerciseRepeats() {
        var rotation = ExerciseRotation(exercises: [a])

        #expect(rotation.next() == a)
        #expect(rotation.next() == a)
    }

    @Test("an empty rotation returns nil")
    func emptyReturnsNil() {
        var rotation = ExerciseRotation(exercises: [])

        #expect(rotation.next() == nil)
    }
}
