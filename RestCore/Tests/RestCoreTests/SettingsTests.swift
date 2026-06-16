import Testing
import Foundation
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

    @Test("pause-during-media defaults to on")
    func pauseDuringMediaDefaultsOn() {
        #expect(Settings().pauseDuringMedia == true)
    }

    @Test("an older saved file without the pauseDuringMedia key decodes to the default (on)")
    func legacyFileDefaultsPauseOn() throws {
        // Encode a settings value with the flag explicitly OFF, then strip the
        // key to simulate a state.json written before the flag existed.
        let data = try JSONEncoder().encode(Settings(pauseDuringMedia: false))
        var dict = try JSONSerialization.jsonObject(with: data) as! [String: Any]
        dict.removeValue(forKey: "pauseDuringMedia")
        let legacy = try JSONSerialization.data(withJSONObject: dict)

        let decoded = try JSONDecoder().decode(Settings.self, from: legacy)

        #expect(decoded.pauseDuringMedia == true)   // missing key → on, not the stripped false
    }
}
