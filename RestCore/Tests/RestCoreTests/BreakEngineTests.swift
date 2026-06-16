import Testing
@testable import RestCore

@Suite("BreakEngine")
struct BreakEngineTests {
    // Durations within the ranges Settings enforces: work >= 15 min,
    // break/snooze >= 1 min. headsUpDuration is an engine parameter (not
    // clamped), so it can stay small.
    private let work = Duration.seconds(15 * 60)
    private let breakLength = Duration.seconds(60)

    private func settings(
        snooze: Duration = .seconds(60),
        maxSnoozes: Int = 2,
        enabled: Set<String>? = nil
    ) -> Settings {
        Settings(
            workInterval: work,
            breakDuration: breakLength,
            snoozeDuration: snooze,
            maxSnoozes: maxSnoozes,
            enabledExerciseIDs: enabled ?? Set(Exercise.catalog.map(\.id))
        )
    }

    @Test("starts in the working phase counting toward the first break")
    func startsWorking() {
        let engine = BreakEngine(settings: settings())

        #expect(engine.state == .working(timeUntilBreak: work))
    }

    @Test("enters heads-up with an exercise when the work interval elapses")
    func entersHeadsUp() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))

        let events = engine.tick(elapsed: work, idle: .zero)

        guard case let .headsUp(exercise, remaining) = engine.state else {
            Issue.record("expected heads-up, got \(engine.state)"); return
        }
        #expect(remaining == .seconds(10))
        #expect(events == [.headsUpStarted(exercise)])
    }

    @Test("heads-up advances to the active break and emits breakStarted")
    func headsUpToActive() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // -> heads-up

        let events = engine.tick(elapsed: .seconds(10), idle: .zero)   // -> active

        guard case let .breakActive(exercise, remaining) = engine.state else {
            Issue.record("expected active, got \(engine.state)"); return
        }
        #expect(remaining == breakLength)
        #expect(events == [.breakStarted(exercise)])
    }

    @Test("the active break completes and returns to a fresh working interval")
    func breakCompletes() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)         // heads-up
        engine.tick(elapsed: .seconds(10), idle: .zero) // active

        let events = engine.tick(elapsed: breakLength, idle: .zero)   // complete

        if case .breakCompleted = events.first {} else { Issue.record("expected breakCompleted, got \(events)") }
        #expect(engine.state == .working(timeUntilBreak: work))
    }

    @Test("snoozing during heads-up postpones the break")
    func snoozePostpones() {
        var engine = BreakEngine(settings: settings(snooze: .seconds(60), maxSnoozes: 1), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // heads-up

        engine.snooze()

        if case .working = engine.state {} else { Issue.record("expected working after snooze") }
        let events = engine.tick(elapsed: .seconds(60), idle: .zero)   // due again after snooze duration
        if case .headsUp = engine.state {} else { Issue.record("expected heads-up again") }
        #expect(events.count == 1)
    }

    @Test("snooze is ignored once the snooze limit is reached")
    func snoozeLimited() {
        var engine = BreakEngine(settings: settings(maxSnoozes: 0), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // heads-up

        #expect(engine.canSnooze == false)
        engine.snooze()

        if case .headsUp = engine.state {} else { Issue.record("snooze should have been ignored") }
    }

    @Test("startNow begins the break immediately and emits breakStarted")
    func startNow() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // heads-up

        let events = engine.startNow()

        if case .breakActive = engine.state {} else { Issue.record("expected active") }
        #expect(events.count == 1)
    }

    @Test("skipping the break abandons it without recording a completion")
    func skip() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // heads-up
        engine.startNow()                          // active

        let events = engine.skip()

        #expect(events.isEmpty)
        #expect(engine.state == .working(timeUntilBreak: work))
    }

    @Test("pausing for the day stops breaks until resumed")
    func pauseResume() {
        var engine = BreakEngine(settings: settings())

        engine.pauseForToday()
        let events = engine.tick(elapsed: work, idle: .zero)

        #expect(events.isEmpty)
        #expect(engine.state == .pausedForToday)

        engine.resume()
        if case .working = engine.state {} else { Issue.record("expected working after resume") }
    }

    @Test("consecutive breaks use different exercises")
    func rotatesExercises() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(1))

        func runOneBreak() -> Exercise {
            engine.tick(elapsed: work, idle: .zero)   // heads-up (exercise chosen)
            guard case let .headsUp(exercise, _) = engine.state else {
                Issue.record("expected heads-up"); return Exercise.catalog[0]
            }
            engine.startNow()
            engine.tick(elapsed: breakLength, idle: .zero)    // complete
            return exercise
        }

        #expect(runOneBreak() != runOneBreak())
    }

    @Test("requestBreak shows the heads-up immediately from working")
    func requestBreak() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))

        let events = engine.requestBreak()

        guard case let .headsUp(exercise, remaining) = engine.state else {
            Issue.record("expected heads-up, got \(engine.state)"); return
        }
        #expect(remaining == .seconds(10))
        #expect(events == [.headsUpStarted(exercise)])
    }

    @Test("no break fires while the mic/camera is active")
    func noHeadsUpWhileMediaActive() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))

        let events = engine.tick(elapsed: work, idle: .zero, mediaActive: true)

        #expect(events.isEmpty)
        #expect(engine.state == .working(timeUntilBreak: work))   // frozen, nothing accrued
    }

    @Test("a call starting during heads-up cancels the break without logging")
    func mediaRisingCancelsHeadsUp() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // -> heads-up

        let events = engine.tick(elapsed: .seconds(1), idle: .zero, mediaActive: true)   // call starts

        #expect(events.isEmpty)
        #expect(engine.state == .working(timeUntilBreak: work))   // reset to a fresh interval
    }

    @Test("a call starting during an active break dismisses it without completing")
    func mediaRisingCancelsActiveBreak() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work, idle: .zero)   // heads-up
        engine.startNow()                          // active

        let events = engine.tick(elapsed: .seconds(1), idle: .zero, mediaActive: true)   // call starts

        #expect(events.isEmpty)   // NOT breakCompleted — no sound, no log
        #expect(engine.state == .working(timeUntilBreak: work))
    }

    @Test("a manual break requested during an ongoing call is honored")
    func manualBreakSurvivesOngoingCall() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: .seconds(1), idle: .zero, mediaActive: true)   // call already in progress

        engine.requestBreak()                                               // user explicitly asks
        if case .headsUp = engine.state {} else { Issue.record("expected heads-up"); return }

        // A further media-active tick is level (not a rising edge) → must not cancel.
        engine.tick(elapsed: .seconds(1), idle: .zero, mediaActive: true)
        if case .headsUp = engine.state {} else { Issue.record("manual break was wrongly cancelled") }
    }

    @Test("the countdown freezes during a call and resumes when it ends")
    func mediaClearsThenBreakFires() {
        var engine = BreakEngine(settings: settings(), headsUpDuration: .seconds(10))
        engine.tick(elapsed: work - .seconds(1), idle: .zero)              // 1s shy of due
        engine.tick(elapsed: .seconds(60), idle: .zero, mediaActive: true) // call: held, still 1s shy
        if case .working = engine.state {} else { Issue.record("expected still working while held"); return }

        let events = engine.tick(elapsed: .seconds(1), idle: .zero)        // call ended → due

        #expect(events.count == 1)   // headsUpStarted
        if case .headsUp = engine.state {} else { Issue.record("expected heads-up after the call ended") }
    }

    @Test("only enabled exercises are used")
    func respectsEnabledExercises() {
        var engine = BreakEngine(settings: settings(enabled: ["calf-raises"]), headsUpDuration: .seconds(10))

        engine.tick(elapsed: work, idle: .zero)

        guard case let .headsUp(exercise, _) = engine.state else { Issue.record("expected heads-up"); return }
        #expect(exercise.id == "calf-raises")
    }
}
