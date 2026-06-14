import Foundation

/// A break the user actually completed.
public struct CompletedBreak: Equatable, Codable, Sendable {
    public let date: Date
    public let exerciseID: String

    public init(date: Date, exerciseID: String) {
        self.date = date
        self.exerciseID = exerciseID
    }
}

/// The history of completed breaks, with simple progress queries. Date math is
/// done through an injected `Calendar` so tests stay deterministic.
public struct BreakLog: Equatable, Codable, Sendable {
    public private(set) var breaks: [CompletedBreak]

    public init(breaks: [CompletedBreak] = []) {
        self.breaks = breaks
    }

    /// Append a completed break to the history.
    public mutating func record(_ completed: CompletedBreak) {
        breaks.append(completed)
    }

    /// How many breaks were completed on the same calendar day as `day`.
    public func count(on day: Date, calendar: Calendar) -> Int {
        breaks.filter { calendar.isDate($0.date, inSameDayAs: day) }.count
    }

    /// Number of consecutive days, ending at `day`, that each have at least one
    /// completed break. Zero if `day` itself has none.
    public func currentStreak(asOf day: Date, calendar: Calendar) -> Int {
        var streak = 0
        var cursor = calendar.startOfDay(for: day)
        while breaks.contains(where: { calendar.isDate($0.date, inSameDayAs: cursor) }) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }
}
