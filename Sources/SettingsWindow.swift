import AppKit
import SwiftUI

/// The Settings window, managed with AppKit. SwiftUI's openWindow from a MenuBarExtra popover can
/// do nothing, or open the window behind other apps, because a menu bar app is never frontmost.
final class SettingsWindow: NSObject, NSWindowDelegate {
    static let shared = SettingsWindow()
    private var window: NSWindow?

    func show() {
        let window = self.window ?? make()
        self.window = window
        // Menu bar apps have no Dock icon and can't take focus; become a regular app while the
        // window is open so it comes to the front and gets keyboard input.
        NSApp.setActivationPolicy(.regular)
        if !window.isVisible { window.center() }
        // The popover and its ••• menu are still closing and holding focus, and the policy change
        // applies a moment later, so a single ordering call often lost. Bring the window forward
        // now, again on the next run-loop turn, and once more after the animations finish.
        func front() {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
        }
        front()
        DispatchQueue.main.async(execute: front)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: front)
    }

    private func make() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: AppModel.shared)))
        window.title = "Buds Control Settings"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.toolbarStyle = .unified
        window.isReleasedWhenClosed = false
        window.delegate = self
        return window
    }

    func windowWillClose(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
    }
}
