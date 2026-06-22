import AppKit
import ApplicationServices

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var hotkeyManager: HotkeyManager?
    private var switcherPanel: SwitcherPanel?
    private var statusItem: NSStatusItem?
    private var accessibilityPollTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        switcherPanel = SwitcherPanel(
            onConfirm: { [weak self] window in self?.focus(window: window) },
            onDismiss: { [weak self] in self?.hidePanel() }
        )

        setupStatusItem()
        checkAccessibilityAndStart()
    }

    private func checkAccessibilityAndStart() {
        if AXIsProcessTrusted() {
            startHotkeyManager()
            return
        }

        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)

        accessibilityPollTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard AXIsProcessTrusted() else { return }
            timer.invalidate()
            self?.startHotkeyManager()
        }
    }

    private func startHotkeyManager() {
        guard hotkeyManager == nil else { return }
        hotkeyManager = HotkeyManager { [weak self] in
            DispatchQueue.main.async {
                self?.togglePanel()
            }
        }
        hotkeyManager?.start()
    }

    private func togglePanel() {
        guard let switcherPanel else { return }

        if switcherPanel.isVisible {
            hidePanel()
            return
        }

        let windows = GhosttyWindowManager.listWindows()
        guard !windows.isEmpty else {
            NSSound.beep()
            return
        }

        NSApp.activate(ignoringOtherApps: true)
        switcherPanel.show(windows: windows)
    }

    private func hidePanel() {
        switcherPanel?.dismiss()
    }

    private func focus(window: GhosttyWindow) {
        hidePanel()
        _ = GhosttyWindowManager.focus(window: window)
    }

    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let button = statusItem?.button else { return }
        button.title = "Ghostty"

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show Switcher", action: #selector(showSwitcherFromMenu), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Request Accessibility Again", action: #selector(requestAccessibilityAgain), keyEquivalent: ""))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit GhosttySwitcherPanel", action: #selector(quit), keyEquivalent: "q"))
        statusItem?.menu = menu
    }

    @objc private func showSwitcherFromMenu() {
        togglePanel()
    }

    @objc private func requestAccessibilityAgain() {
        hotkeyManager = nil
        checkAccessibilityAndStart()
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
