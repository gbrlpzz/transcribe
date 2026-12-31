import Carbon

/// The one global hotkey, through the Carbon event API (needs no permission).
enum HotKey {
    private static var action: () -> Void = {}

    /// False when another app already owns the combination.
    static func register(_ combo: (modifiers: UInt32, keyCode: UInt32), action: @escaping () -> Void) -> Bool {
        self.action = action
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in HotKey.action(); return noErr },
                            1, &pressed, nil, nil)
        var ref: EventHotKeyRef?
        return RegisterEventHotKey(combo.keyCode, combo.modifiers,
                                   EventHotKeyID(signature: 0x5452_5343 /* TRSC */, id: 1),
                                   GetApplicationEventTarget(), 0, &ref) == noErr
    }
}
