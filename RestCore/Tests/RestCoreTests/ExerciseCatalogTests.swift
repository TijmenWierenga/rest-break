import Testing
@testable import RestCore

@Suite("Exercise catalog")
struct ExerciseCatalogTests {
    @Test("the catalog provides a set of distinct exercises")
    func catalogHasDistinctExercises() {
        let catalog = Exercise.catalog

        #expect(catalog.count >= 10)
        #expect(Set(catalog.map(\.id)).count == catalog.count)   // ids are unique
    }

    @Test("every catalog exercise has a name, a cue, and step-by-step instructions")
    func everyExerciseIsFullyDescribed() {
        for exercise in Exercise.catalog {
            #expect(!exercise.name.isEmpty)
            #expect(!exercise.cue.isEmpty)
            #expect(exercise.steps.count >= 2)
            #expect(exercise.steps.allSatisfy { !$0.isEmpty })
        }
    }
}
