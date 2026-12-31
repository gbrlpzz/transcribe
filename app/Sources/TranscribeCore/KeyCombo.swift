import Carbon

/// "ctrl+option+space" → Carbon modifier mask and virtual key code.
public enum KeyCombo {
    public static func parse(_ spec: String) -> (modifiers: UInt32, keyCode: UInt32)? {
        let parts = spec.lowercased().split(separator: "+").map(String.init)
        guard !parts.isEmpty else { return nil }
        var modifiers: UInt32 = 0
        var keyName = ""
        for part in parts {
            switch part {
            case "ctrl", "control": modifiers |= UInt32(controlKey)
            case "option", "alt": modifiers |= UInt32(optionKey)
            case "shift": modifiers |= UInt32(shiftKey)
            case "cmd", "command": modifiers |= UInt32(cmdKey)
            default: keyName = part
            }
        }
        guard let code = keyCode(for: keyName) else { return nil }
        return (modifiers, code)
    }

    private static func keyCode(for name: String) -> UInt32? {
        let special: [String: UInt32] = [
            "space": 49, "return": 36, "enter": 36, "tab": 48, "escape": 53,
            "delete": 51, "backspace": 51, "up": 126, "down": 125, "left": 123,
            "right": 124, "f1": 122, "f2": 120, "f3": 99, "f4": 118, "f5": 96,
            "f6": 97, "f7": 98, "f8": 100, "f9": 101, "f10": 109, "f11": 103,
            "f12": 111, "quote": 39, "period": 47, "comma": 43, "slash": 44,
            "semicolon": 41, "equal": 24, "minus": 27, "bracketleft": 33,
            "bracketright": 30, "backslash": 42,
        ]
        if let code = special[name] { return code }
        guard name.count == 1, let key = name.first,
              let code = Self.ansi.firstIndex(of: key), key != "." else { return nil }
        return UInt32(code)
    }

    /// Letters and digits in virtual-key order (US positions): a character's
    /// index is its key code. "." marks codes that are not a letter or digit.
    private static let ansi = Array("asdfhgzxcv.bqweryt123465.97.80.ou.ip.lj.k....nm")
}
