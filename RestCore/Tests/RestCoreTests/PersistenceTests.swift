import Testing
import Foundation
@testable import RestCore

@Suite("Persistence")
struct PersistenceTests {
    @Test("settings survive a JSON encode/decode round-trip")
    func settingsRoundTrip() throws {
        let settings = Settings(workInterval: .seconds(45 * 60), maxSnoozes: 3)

        let data = try JSONEncoder().encode(settings)
        let decoded = try JSONDecoder().decode(Settings.self, from: data)

        #expect(decoded == settings)
    }

    @Test("the full persisted state survives a JSON round-trip")
    func stateRoundTrip() throws {
        let state = PersistedState(
            settings: Settings(),
            log: BreakLog(breaks: [
                CompletedBreak(date: Date(timeIntervalSince1970: 1_700_000_000), exerciseID: "air-squats"),
                CompletedBreak(date: Date(timeIntervalSince1970: 1_700_086_400), exerciseID: "calf-raises"),
            ])
        )

        let data = try JSONEncoder().encode(state)
        let decoded = try JSONDecoder().decode(PersistedState.self, from: data)

        #expect(decoded == state)
    }
}
