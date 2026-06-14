import Foundation

extension Duration {
    /// Whole seconds, floored (drops any sub-second remainder).
    var wholeSeconds: Int { Int(components.seconds) }

    /// "m:ss" form for countdown display, never negative.
    var clockString: String {
        let total = max(0, wholeSeconds)
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
