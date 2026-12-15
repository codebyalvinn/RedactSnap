import Carbon.HIToolbox

/// Hotkey global via Carbon (`⌘⇧X`, `⌥⌘X`), tanpa izin Accessibility.
/// Harus hidup selama aplikasi berjalan: handler Carbon memegang pointer tak-retained ke instance ini.
@MainActor
final class HotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private let onFire: () -> Void
    private let keyCode: UInt32
    private let modifiers: UInt32
    private let identifier: UInt32

    /// `identifier` membedakan hotkey; tiap manager hanya menangani miliknya.
    init(keyCode: Int = kVK_ANSI_X, modifiers: Int = cmdKey | shiftKey, identifier: UInt32 = 1,
         onFire: @escaping () -> Void) {
        self.keyCode = UInt32(keyCode)
        self.modifiers = UInt32(modifiers)
        self.identifier = identifier
        self.onFire = onFire
    }

    /// Mengembalikan `false` bila handler atau hotkey gagal didaftarkan.
    func register() -> Bool {
        guard hotKeyRef == nil else { return true }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { event, _, userData in
                guard let userData, let event else { return OSStatus(eventNotHandledErr) }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                var pressed = EventHotKeyID()
                let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                               nil, MemoryLayout<EventHotKeyID>.size, nil, &pressed)
                // Bukan hotkey ini: biarkan handler berikutnya.
                guard status == noErr, pressed.id == manager.identifier else { return OSStatus(eventNotHandledErr) }
                // Event Carbon selalu dikirim di main thread.
                MainActor.assumeIsolated { manager.onFire() }
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &handlerRef
        )
        guard installStatus == noErr else { return false }

        let hotKeyID = EventHotKeyID(signature: 0x5244_534E /* "RDSN" */, id: identifier)
        let registerStatus = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
        return registerStatus == noErr
    }
}
