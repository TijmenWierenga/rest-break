import AppKit

/// Plays subtle built-in macOS sounds at break start and end.
final class SoundPlayer {
    var enabled: Bool = true

    func playStart() { play("Ping") }
    func playEnd() { play("Glass") }

    private func play(_ name: String) {
        guard enabled else { return }
        NSSound(named: NSSound.Name(name))?.play()
    }
}
