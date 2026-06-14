import AppKit
import SwiftUI
import RestCore

/// Reconciles on-screen windows to the engine state: a small heads-up banner
/// during the warning, a full-screen overlay across every display during the
/// break, and nothing while working or paused.
@MainActor
final class BreakWindowPresenter {
    private unowned let model: AppModel
    private var overlayWindows: [NSWindow] = []
    private var bannerWindow: NSWindow?

    init(model: AppModel) { self.model = model }

    func update(for state: EngineState) {
        switch state {
        case .headsUp:
            hideOverlay()
            showBanner()
        case .breakActive:
            hideBanner()
            showOverlay()
        case .working, .pausedForToday:
            hideBanner()
            hideOverlay()
        }
    }

    // MARK: Full-screen overlay (all displays)

    private func showOverlay() {
        guard overlayWindows.isEmpty else { return }
        overlayWindows = NSScreen.screens.map { screen in
            let window = OverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.level = .screenSaver
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.contentView = NSHostingView(rootView: BreakOverlayView().environmentObject(model))
            window.setFrame(screen.frame, display: true)
            return window
        }
        NSApp.activate(ignoringOtherApps: true)
        overlayWindows.first?.makeKeyAndOrderFront(nil)
        overlayWindows.dropFirst().forEach { $0.orderFrontRegardless() }
    }

    private func hideOverlay() {
        overlayWindows.forEach { $0.orderOut(nil) }
        overlayWindows.removeAll()
    }

    // MARK: Heads-up banner

    private func showBanner() {
        guard bannerWindow == nil else { return }
        let size = NSSize(width: 480, height: 96)
        let window = OverlayWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.level = .floating
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: HeadsUpView().environmentObject(model))
        if let screen = NSScreen.main {
            let frame = screen.visibleFrame
            window.setFrameOrigin(NSPoint(x: frame.midX - size.width / 2, y: frame.maxY - size.height - 24))
        }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        bannerWindow = window
    }

    private func hideBanner() {
        bannerWindow?.orderOut(nil)
        bannerWindow = nil
    }
}
