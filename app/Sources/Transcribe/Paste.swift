import AppKit

enum Paste {
    /// Put the transcript on the pasteboard, and take it off again after an
    /// hour unless the user has replaced it.
    static func copy(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        DispatchQueue.main.asyncAfter(deadline: .now() + 60 * 60) {
            if pasteboard.string(forType: .string) == text { pasteboard.clearContents() }
        }
    }

    /// ⌘V into the frontmost app (requires Accessibility permission).
    ///
    /// Empirical settle wait (field-proven since v0.2): a synthetic ⌘V fired
    /// in the same event-loop tick as the hotkey races the frontmost app's
    /// input handling — Electron apps and terminals drop or misorder it.
    static func commandV() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
            let source = CGEventSource(stateID: .combinedSessionState)
            for down in [true, false] {
                let key = CGEvent(keyboardEventSource: source, virtualKey: 9 /* V */, keyDown: down)
                key?.flags = .maskCommand
                key?.post(tap: .cghidEventTap)
            }
        }
    }
}
