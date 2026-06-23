import AppKit

/// Pastes text at the current cursor position in whatever app is focused
/// (e.g. the Claude Code input bar in VS Code). Uses clipboard + synthesized
/// Cmd+V — the method that reliably reaches the VS Code webview, since there is
/// no first-party API to inject into it. Requires Accessibility permission.
enum Injector {
    static func paste(_ text: String) {
        let pasteboard = NSPasteboard.general

        // Preserve the user's existing clipboard, restore it afterwards.
        let previous = pasteboard.string(forType: .string)

        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)

        sendCommandV()

        // Restore the old clipboard shortly after the paste lands.
        if let previous {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                pasteboard.clearContents()
                pasteboard.setString(previous, forType: .string)
            }
        }
    }

    private static func sendCommandV() {
        let source = CGEventSource(stateID: .combinedSessionState)
        let vKey: CGKeyCode = 0x09  // "v"

        let down = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: true)
        down?.flags = .maskCommand
        let up = CGEvent(keyboardEventSource: source, virtualKey: vKey, keyDown: false)
        up?.flags = .maskCommand

        down?.post(tap: .cghidEventTap)
        up?.post(tap: .cghidEventTap)
    }
}
