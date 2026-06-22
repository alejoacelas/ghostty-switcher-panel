import AppKit

struct GhosttyWindow {
    let title: String
    let axWindow: AXUIElement
    let pid: pid_t
    let runningApplication: NSRunningApplication
}
