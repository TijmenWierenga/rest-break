import AppKit

/// A borderless window that is still allowed to become key, so SwiftUI controls
/// inside the overlay (e.g. the Skip button) can receive clicks. Plain
/// borderless `NSWindow`s refuse key status by default.
final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
