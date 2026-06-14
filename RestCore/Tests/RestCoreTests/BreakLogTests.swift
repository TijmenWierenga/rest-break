import Testing
import Foundation
@testable import RestCore

@Suite("BreakLog")
struct BreakLogTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    private func day(_ year: Int, _ month: Int, _ d: Int, hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: d, hour: hour))!
    }

    @Test("counts only the breaks taken on a given calendar day, ignoring time")
    func countsBreaksOnDay() {
        let log = BreakLog(breaks: [
            CompletedBreak(date: day(2026, 6, 14, hour: 9), exerciseID: "a"),
            CompletedBreak(date: day(2026, 6, 14, hour: 17), exerciseID: "b"),
            CompletedBreak(date: day(2026, 6, 13, hour: 10), exerciseID: "c"),
        ])

        #expect(log.count(on: day(2026, 6, 14), calendar: calendar) == 2)
        #expect(log.count(on: day(2026, 6, 13), calendar: calendar) == 1)
        #expect(log.count(on: day(2026, 6, 12), calendar: calendar) == 0)
    }

    @Test("a current streak counts consecutive days ending at the given day")
    func currentStreakConsecutive() {
        let log = BreakLog(breaks: [
            CompletedBreak(date: day(2026, 6, 12), exerciseID: "a"),
            CompletedBreak(date: day(2026, 6, 13), exerciseID: "a"),
            CompletedBreak(date: day(2026, 6, 14), exerciseID: "a"),
        ])

        #expect(log.currentStreak(asOf: day(2026, 6, 14), calendar: calendar) == 3)
    }

    @Test("a streak is zero when the given day has no breaks")
    func streakZeroWhenNoBreakToday() {
        let log = BreakLog(breaks: [
            CompletedBreak(date: day(2026, 6, 13), exerciseID: "a"),
        ])

        #expect(log.currentStreak(asOf: day(2026, 6, 14), calendar: calendar) == 0)
    }

    @Test("a streak stops at the first gap")
    func streakStopsAtGap() {
        let log = BreakLog(breaks: [
            CompletedBreak(date: day(2026, 6, 10), exerciseID: "a"),
            // gap on the 11th
            CompletedBreak(date: day(2026, 6, 12), exerciseID: "a"),
            CompletedBreak(date: day(2026, 6, 13), exerciseID: "a"),
            CompletedBreak(date: day(2026, 6, 14), exerciseID: "a"),
        ])

        #expect(log.currentStreak(asOf: day(2026, 6, 14), calendar: calendar) == 3)
    }
}
