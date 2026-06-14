import Testing
@testable import RestCore

@Suite("WorkTimer")
struct WorkTimerTests {
    @Test("a break is due once active time reaches the work interval")
    func breakDueAtInterval() {
        var timer = WorkTimer(workInterval: .seconds(30 * 60))

        timer.advance(activeTime: .seconds(30 * 60))

        #expect(timer.isBreakDue)
    }

    @Test("taking a break resets the countdown toward the next break")
    func takingBreakResets() {
        var timer = WorkTimer(workInterval: .seconds(30 * 60))
        timer.advance(activeTime: .seconds(30 * 60))
        #expect(timer.isBreakDue)

        timer.takeBreak()

        #expect(!timer.isBreakDue)
    }

    @Test("active ticks accrue toward the next break")
    func activeTicksAccrue() {
        var timer = WorkTimer(workInterval: .seconds(10), awayThreshold: .seconds(300))

        timer.tick(elapsed: .seconds(10), idle: .zero)

        #expect(timer.isBreakDue)
    }

    @Test("no work accrues while idle past the away threshold")
    func noAccrualWhileAway() {
        var timer = WorkTimer(workInterval: .seconds(10), awayThreshold: .seconds(300))

        timer.tick(elapsed: .seconds(600), idle: .seconds(300))

        #expect(!timer.isBreakDue)
    }

    @Test("being away past the threshold resets accrued work time")
    func longIdleResets() {
        var timer = WorkTimer(workInterval: .seconds(10), awayThreshold: .seconds(300))
        timer.tick(elapsed: .seconds(9), idle: .zero)   // 9s accrued, just shy
        #expect(!timer.isBreakDue)

        timer.tick(elapsed: .seconds(1), idle: .seconds(300))   // stepped away → reset
        timer.tick(elapsed: .seconds(9), idle: .zero)           // back, 9s again

        #expect(!timer.isBreakDue)   // would be due (18s) if the reset hadn't happened
    }

    @Test("snoozing a due break postpones it by the snooze duration")
    func snoozePostpones() {
        var timer = WorkTimer(workInterval: .seconds(30), snoozeDuration: .seconds(5), maxSnoozes: 2)
        timer.advance(activeTime: .seconds(30))
        #expect(timer.isBreakDue)

        timer.snooze()
        #expect(!timer.isBreakDue)

        timer.advance(activeTime: .seconds(5))
        #expect(timer.isBreakDue)
    }

    @Test("snoozing is limited to the maximum number of times")
    func snoozeLimited() {
        var timer = WorkTimer(workInterval: .seconds(30), snoozeDuration: .seconds(5), maxSnoozes: 2)
        timer.advance(activeTime: .seconds(30))

        #expect(timer.canSnooze)
        timer.snooze()
        #expect(timer.canSnooze)
        timer.snooze()
        #expect(!timer.canSnooze)
    }

    @Test("taking a break restores snoozes")
    func takeBreakRestoresSnoozes() {
        var timer = WorkTimer(workInterval: .seconds(30), snoozeDuration: .seconds(5), maxSnoozes: 1)
        timer.advance(activeTime: .seconds(30))
        timer.snooze()
        #expect(!timer.canSnooze)

        timer.takeBreak()

        #expect(timer.canSnooze)
    }

    @Test("a timer built from settings uses the settings' work interval")
    func builtFromSettings() {
        let settings = Settings(workInterval: .seconds(20 * 60))
        var timer = WorkTimer(settings: settings)

        timer.advance(activeTime: .seconds(20 * 60))

        #expect(timer.isBreakDue)
    }

    @Test("remaining reports the active time left until the next break")
    func remainingCountsDown() {
        var timer = WorkTimer(workInterval: .seconds(30))
        #expect(timer.remaining == .seconds(30))

        timer.advance(activeTime: .seconds(10))

        #expect(timer.remaining == .seconds(20))
    }

    @Test("remaining never goes below zero")
    func remainingClampsAtZero() {
        var timer = WorkTimer(workInterval: .seconds(30))

        timer.advance(activeTime: .seconds(40))

        #expect(timer.remaining == .zero)
    }
}
