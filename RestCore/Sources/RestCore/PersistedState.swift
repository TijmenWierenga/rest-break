/// The complete app state written to disk: the user's settings plus their
/// break history. Encoded as JSON to a file in Application Support by the shell.
public struct PersistedState: Equatable, Codable, Sendable {
    public var settings: Settings
    public var log: BreakLog

    public init(settings: Settings = Settings(), log: BreakLog = BreakLog()) {
        self.settings = settings
        self.log = log
    }
}
