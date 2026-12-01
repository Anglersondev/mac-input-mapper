import Carbon

/// This is a registered chord. No arbitrary key events are delivered by this handler.
final class EmergencyHotKey {
    private static let signature: OSType = 0x4D494D50
    private var handler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private var action: (() -> Void)?

    func start(_ action: @escaping () -> Void) -> Bool {
        guard hotKey == nil else { return true }
        self.action = action
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        let target = GetApplicationEventTarget()
        let installed = InstallEventHandler(target, { _, event, data in
            guard let event, let data else { return OSStatus(eventNotHandledErr) }
            var value = EventHotKeyID()
            guard GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                    EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &value) == noErr,
                  value.signature == EmergencyHotKey.signature, value.id == 1 else {
                return OSStatus(eventNotHandledErr)
            }
            Unmanaged<EmergencyHotKey>.fromOpaque(data).takeUnretainedValue().action?()
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard installed == noErr else { return false }
        let result = RegisterEventHotKey(UInt32(kVK_Escape), UInt32(controlKey | optionKey | shiftKey | cmdKey),
                                         EventHotKeyID(signature: Self.signature, id: 1), target, 0, &hotKey)
        if result != noErr { stop() }
        return result == noErr
    }

    func stop() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
        action = nil
    }
}
