import Carbon
import Foundation

/// Global hotkey via the Carbon event API.
/// Each HotKey instance registers a unique ID and verifies
/// that received Carbon events match its own registration.
final class HotKey {
    enum Action {
        case pressed
    }

    var onAction: ((Action) -> Void)?

    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    private static var nextID: UInt32 = 1
    private static let lock = NSLock()

    private let hotKeyID: EventHotKeyID

    init() {
        Self.lock.lock()
        let currentID = Self.nextID
        Self.nextID += 1
        Self.lock.unlock()

        self.hotKeyID = EventHotKeyID(
            signature: OSType(0x5452_5343), // "TRSC"
            id: currentID
        )
    }

    /// Register a hotkey. `modifiers` uses Carbon masks (cmdKey, optionKey, ...).
    /// Returns false if the combination is already taken by another app.
    @discardableResult
    func register(modifiers: UInt32, keyCode: UInt32) -> Bool {
        unregister()

        var eventType = [
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                          eventKind: UInt32(kEventHotKeyPressed)),
        ]
        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let handler: EventHandlerUPP = { _, event, userData in
            guard let userData else { return noErr }
            let hotKey = Unmanaged<HotKey>.fromOpaque(userData).takeUnretainedValue()
            let kind = EventParamName(kEventParamDirectObject)
            var id = EventHotKeyID()
            GetEventParameter(event, kind, EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &id)

            // Strict ID match: only handle events meant for this specific instance
            guard id.id == hotKey.hotKeyID.id && id.signature == hotKey.hotKeyID.signature else {
                return noErr
            }

            guard GetEventKind(event) == UInt32(kEventHotKeyPressed) else { return noErr }
            hotKey.onAction?(.pressed)
            return noErr
        }
        InstallEventHandler(GetApplicationEventTarget(), handler, 1, &eventType,
                            selfPtr, &handlerRef)

        let status = RegisterEventHotKey(keyCode, modifiers, hotKeyID,
                                         GetApplicationEventTarget(), 0, &hotKeyRef)
        if status != noErr {
            NSLog("Transcribe: failed to register hotkey ID %d (status %d)", hotKeyID.id, status)
            return false
        }
        return true
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let handlerRef {
            RemoveEventHandler(handlerRef)
            self.handlerRef = nil
        }
    }

    deinit { unregister() }
}
