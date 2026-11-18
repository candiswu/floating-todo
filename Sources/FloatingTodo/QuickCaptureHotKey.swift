import Carbon

/// A system-wide keyboard shortcut (default ⌃⌥N) that works from any app.
/// Uses Carbon's RegisterEventHotKey, which needs no special macOS permission.
/// To change the shortcut, edit `keyCode` / `modifiers` below.
@MainActor
final class QuickCaptureHotKey {
    private let keyCode = UInt32(kVK_ANSI_N)
    private let modifiers = UInt32(controlKey | optionKey)

    private var hotKeyRef: EventHotKeyRef?
    private let action: () -> Void

    init(action: @escaping () -> Void) {
        self.action = action
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            guard let userData else { return noErr }
            let hotKey = Unmanaged<QuickCaptureHotKey>.fromOpaque(userData).takeUnretainedValue()
            MainActor.assumeIsolated { hotKey.action() }
            return noErr
        }, 1, &eventType, selfPointer, nil)
        let id = EventHotKeyID(signature: OSType(0x46544F44), id: 1) // "FTOD"
        RegisterEventHotKey(keyCode, modifiers, id, GetApplicationEventTarget(), 0, &hotKeyRef)
    }
}
