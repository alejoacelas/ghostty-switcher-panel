import AppKit
import ApplicationServices

enum GhosttyWindowManager {
    private static let ghosttyBundleID = "com.mitchellh.ghostty"

    static func listWindows() -> [GhosttyWindow] {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: ghosttyBundleID).first else {
            return []
        }

        let appRef = AXUIElementCreateApplication(app.processIdentifier)
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(appRef, kAXWindowsAttribute as CFString, &value)
        guard result == .success, let windows = value as? [AXUIElement] else {
            return []
        }

        return windows.compactMap { window in
            guard let title = stringAttribute(kAXTitleAttribute, from: window)?
                .trimmingCharacters(in: .whitespacesAndNewlines),
                  !title.isEmpty
            else {
                return nil
            }

            if boolAttribute(kAXMinimizedAttribute, from: window) == true {
                return nil
            }

            return GhosttyWindow(
                title: title,
                axWindow: window,
                pid: app.processIdentifier,
                runningApplication: app
            )
        }
    }

    @discardableResult
    static func focus(window: GhosttyWindow) -> Bool {
        window.runningApplication.activate(options: [.activateAllWindows])

        _ = AXUIElementSetAttributeValue(window.axWindow, kAXMainAttribute as CFString, kCFBooleanTrue)
        _ = AXUIElementSetAttributeValue(window.axWindow, kAXFocusedAttribute as CFString, kCFBooleanTrue)
        let raiseResult = AXUIElementPerformAction(window.axWindow, kAXRaiseAction as CFString)
        return raiseResult == .success
    }

    private static func stringAttribute(_ attribute: String, from element: AXUIElement) -> String? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard result == .success else { return nil }
        return value as? String
    }

    private static func boolAttribute(_ attribute: String, from element: AXUIElement) -> Bool? {
        var value: CFTypeRef?
        let result = AXUIElementCopyAttributeValue(element, attribute as CFString, &value)
        guard result == .success else { return nil }
        return (value as? Bool) ?? ((value as? NSNumber)?.boolValue)
    }
}
