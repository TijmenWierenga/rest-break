import SwiftUI
import RestCore

/// The imperative shell's coordinator. Drives the pure `BreakEngine` on a real
/// 1-second timer (feeding it real idle time), reacts to its events (sounds,
/// logging, persistence), publishes state to SwiftUI, and exposes user actions.
@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var state: EngineState = .working(timeUntilBreak: .zero)
    @Published private(set) var settings: RestCore.Settings
    @Published private(set) var todayCount: Int = 0
    @Published private(set) var streak: Int = 0
    @Published private(set) var canSnooze: Bool = false
    /// Whether breaks are currently being held because the mic/camera is in use.
    @Published private(set) var mediaActive: Bool = false

    var isPaused: Bool {
        if case .pausedForToday = state { return true }
        return false
    }

    private var engine: BreakEngine
    private var log: BreakLog
    private let store = Store()
    private let sounds = SoundPlayer()
    private let calendar = Calendar.current
    private var capture = CaptureMonitor()
    private var timer: Timer?
    private lazy var presenter = BreakWindowPresenter(model: self)

    init() {
        let persisted = store.load()
        settings = persisted.settings
        log = persisted.log
        engine = BreakEngine(settings: persisted.settings)
        sounds.enabled = persisted.settings.soundEnabled
        state = engine.state
        canSnooze = engine.canSnooze
        refreshStats()
        startTimer()
    }

    private func startTimer() {
        // .default mode (not .common): while a menu or other UI tracking is
        // active the timer pauses, so the open menu isn't rebuilt every second
        // (which caused a hover/divider glitch). The countdown simply snapshots
        // while the menu is open — standard menu behavior — and resumes on close.
        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .default)
        self.timer = timer
    }

    private func tick() {
        let idle = Duration.seconds(Int(IdleMonitor.idleSeconds()))
        // Only poll the capture devices when the feature is on, so disabling it
        // is a clean no-op that behaves exactly like before.
        let media = settings.pauseDuringMedia && capture.isActive()
        process(engine.tick(elapsed: .seconds(1), idle: idle, mediaActive: media))
        mediaActive = media
        publish()
    }

    private func process(_ events: [BreakEvent]) {
        for event in events {
            switch event {
            case .headsUpStarted:
                break   // the heads-up banner appears via the presenter
            case .breakStarted:
                sounds.playStart()
            case let .breakCompleted(exercise):
                sounds.playEnd()
                log.record(CompletedBreak(date: Date(), exerciseID: exercise.id))
                persist()
                refreshStats()
            }
        }
    }

    private func publish() {
        state = engine.state
        canSnooze = engine.canSnooze
        presenter.update(for: state)
    }

    private func refreshStats() {
        let now = Date()
        todayCount = log.count(on: now, calendar: calendar)
        streak = log.currentStreak(asOf: now, calendar: calendar)
    }

    private func persist() {
        store.save(PersistedState(settings: settings, log: log))
    }

    // MARK: - User actions

    func takeBreakNow() { process(engine.requestBreak()); publish() }
    func snooze() { engine.snooze(); publish() }
    func startNow() { process(engine.startNow()); publish() }
    func skip() { engine.skip(); publish() }
    func pauseForToday() { engine.pauseForToday(); publish() }
    func resume() { engine.resume(); publish() }

    /// Apply edited settings. Re-clamps through `Settings.init`, rebuilds the
    /// engine only when timing-related values changed (so toggling sound doesn't
    /// reset the countdown), and persists.
    func applySettings(_ proposed: RestCore.Settings) {
        let clamped = RestCore.Settings(
            workInterval: proposed.workInterval,
            breakDuration: proposed.breakDuration,
            snoozeDuration: proposed.snoozeDuration,
            maxSnoozes: proposed.maxSnoozes,
            awayThreshold: proposed.awayThreshold,
            enabledExerciseIDs: proposed.enabledExerciseIDs,
            soundEnabled: proposed.soundEnabled,
            pauseDuringMedia: proposed.pauseDuringMedia
        )
        // Note: pauseDuringMedia is deliberately excluded — toggling it must not
        // rebuild the engine and reset the running countdown.
        let timingChanged =
            clamped.workInterval != settings.workInterval ||
            clamped.breakDuration != settings.breakDuration ||
            clamped.snoozeDuration != settings.snoozeDuration ||
            clamped.maxSnoozes != settings.maxSnoozes ||
            clamped.awayThreshold != settings.awayThreshold ||
            clamped.enabledExerciseIDs != settings.enabledExerciseIDs

        settings = clamped
        sounds.enabled = clamped.soundEnabled
        if timingChanged {
            engine = BreakEngine(settings: clamped)
            publish()
        }
        persist()
    }
}
