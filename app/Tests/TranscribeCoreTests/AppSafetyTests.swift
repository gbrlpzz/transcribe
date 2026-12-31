import Carbon
import Foundation
import TranscribeCore

// What the menu-bar app leans on around the recognizer: hotkey parsing,
// session start, microphone changes, permissions, updates.
enum AppSafetyTests {

    // MARK: Hotkey

    static func everyLetterAndDigitMapsToItsOwnKey() throws {
        let codes: [String: Int] = [
            "a": kVK_ANSI_A, "b": kVK_ANSI_B, "c": kVK_ANSI_C, "d": kVK_ANSI_D, "e": kVK_ANSI_E,
            "f": kVK_ANSI_F, "g": kVK_ANSI_G, "h": kVK_ANSI_H, "i": kVK_ANSI_I, "j": kVK_ANSI_J,
            "k": kVK_ANSI_K, "l": kVK_ANSI_L, "m": kVK_ANSI_M, "n": kVK_ANSI_N, "o": kVK_ANSI_O,
            "p": kVK_ANSI_P, "q": kVK_ANSI_Q, "r": kVK_ANSI_R, "s": kVK_ANSI_S, "t": kVK_ANSI_T,
            "u": kVK_ANSI_U, "v": kVK_ANSI_V, "w": kVK_ANSI_W, "x": kVK_ANSI_X, "y": kVK_ANSI_Y,
            "z": kVK_ANSI_Z, "0": kVK_ANSI_0, "1": kVK_ANSI_1, "2": kVK_ANSI_2, "3": kVK_ANSI_3,
            "4": kVK_ANSI_4, "5": kVK_ANSI_5, "6": kVK_ANSI_6, "7": kVK_ANSI_7, "8": kVK_ANSI_8,
            "9": kVK_ANSI_9,
        ]
        let wrong = codes.filter { KeyCombo.parse("ctrl+\($0.key)")?.keyCode != UInt32($0.value) }.keys.sorted()
        try require(wrong.isEmpty, "wrong key codes: \(wrong.joined())")
    }

    static func hotkeyParsesModifiersAndRejectsUnknownKeys() throws {
        let combo = KeyCombo.parse("Ctrl+Option+Space")
        try requireEqual(combo?.keyCode, UInt32(kVK_Space))
        try requireEqual(combo?.modifiers, UInt32(controlKey | optionKey))
        try require(KeyCombo.parse("ctrl+é") == nil && KeyCombo.parse("ctrl+[") == nil && KeyCombo.parse("ctrl") == nil)
    }

    static var allTests: [(String, TestCase)] {
        [
            ("everyLetterAndDigitMapsToItsOwnKey", everyLetterAndDigitMapsToItsOwnKey),
            ("hotkeyParsesModifiersAndRejectsUnknownKeys", hotkeyParsesModifiersAndRejectsUnknownKeys),
        ]
    }
}
