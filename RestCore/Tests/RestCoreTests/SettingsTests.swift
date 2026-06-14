import Testing
@testable import RestCore

@Suite("Settings")
struct SettingsTests {
    @Test("clamps the work interval into the allowed range")
    func clampsWorkInterval() {
        #expect(Settings(workInterval: .seconds(5 * 60)).workInterval == .seconds(15 * 60))    // too low
        #expect(Settings(workInterval: .seconds(120 * 60)).workInterval == .seconds(90 * 60))  // too high
        #expect(Settings(workInterval: .seconds(30 * 60)).workInterval == .seconds(30 * 60))   // in range
    }

    @Test("clamps the maximum number of snoozes into a sensible range")
    func clampsMaxSnoozes() {
        #expect(Settings(maxSnoozes: -3).maxSnoozes == 0)
        #expect(Settings(maxSnoozes: 99).maxSnoozes == 5)
        #expect(Settings(maxSnoozes: 2).maxSnoozes == 2)
    }

    @Test("provides the agreed defaults")
    func defaults() {
        let settings = Settings()

        #expect(settings.workInterval == .seconds(30 * 60))
        #expect(settings.breakDuration == .seconds(3 * 60))
        #expect(settings.snoozeDuration == .seconds(5 * 60))
        #expect(settings.maxSnoozes == 2)
        #expect(settings.awayThreshold == .seconds(5 * 60))
        #expect(settings.soundEnabled == true)
    }

    @Test("by default every catalog exercise is enabled")
    func defaultsEnableAllCatalogExercises() {
        let settings = Settings()

        #expect(settings.enabledExerciseIDs == Set(Exercise.catalog.map(\.id)))
    }
}
