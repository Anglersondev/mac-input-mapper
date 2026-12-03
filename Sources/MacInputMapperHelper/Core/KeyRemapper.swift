import AppKit
import MacInputMapperShared

/// Mantém o destino escolhido no aperto até a soltura, mesmo se o app ou os modificadores mudarem.
final class KeyRemapper {
    private enum Physical: Hashable { case key(UInt16), media(Int), hid(Trigger) }
    private enum Captured {
        case timed(Trigger)
        case direct(KeyCombo)
        case ignored
    }

    let gestures: ButtonEngine
    private let store: ConfigStore
    private let frontApplication: () -> String?
    private let sendKey: (CGKeyCode, CGEventFlags, Bool, Bool) -> Void
    var handlesEmergencyShortcut = true
    private struct Output {
        let combo: KeyCombo
        var count: Int
    }
    private var outputs: [CGKeyCode: Output] = [:]
    private var captured: [Physical: Captured] = [:]

    init(store: ConfigStore, frontApplication: @escaping () -> String? = { FrontApp.bundleID },
         sendKey: @escaping (CGKeyCode, CGEventFlags, Bool, Bool) -> Void = ActionRunner.keyEvent) {
        self.store = store
        self.frontApplication = frontApplication
        self.sendKey = sendKey
        gestures = ButtonEngine(environment: .init(
            actions: { store.actions(for: $0, app: $1) },
            frontApp: frontApplication,
            doubleClickInterval: { NSEvent.doubleClickInterval },
            perform: { ActionRunner.perform($0) },
            passthrough: { ActionRunner.passthrough($0, modifiers: $1) },
            replayPress: { _, _ in },
            scheduler: MainQueueScheduler()
        ))
    }

    var hasCapturedKeys: Bool { !captured.isEmpty }

    /// Solta saídas sintéticas mesmo quando o aperto físico nunca será seguido pela soltura.
    func reset(keepPhysicalReleases: Bool) {
        if keepPhysicalReleases { gestures.reset() } else { gestures.forgetAll() }
        for output in outputs.values { send(output.combo, down: false) }
        outputs.removeAll()
        captured = keepPhysicalReleases ? captured.mapValues { state in
            if case .timed = state { return state }
            return .ignored
        } : [:]
    }

    func pause() {
        reset(keepPhysicalReleases: true)
        if store.config.enabled { store.config.enabled = false }
    }

    private func begin(_ combo: KeyCombo) -> Bool {
        if var output = outputs[combo.keyCode] {
            // Mixing two modifier masks on one held virtual key has no well-defined key-up.
            guard output.combo.modifiers == combo.modifiers else { return false }
            output.count += 1
            outputs[combo.keyCode] = output
        } else {
            outputs[combo.keyCode] = Output(combo: combo, count: 1)
            send(combo, down: true)
        }
        return true
    }

    private func end(_ combo: KeyCombo) {
        guard var output = outputs[combo.keyCode] else { return }
        output.count -= 1
        if output.count == 0 {
            outputs.removeValue(forKey: combo.keyCode)
            send(output.combo, down: false)
        } else {
            outputs[combo.keyCode] = output
        }
    }

    /// true suprime o evento original.
    func handle(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let physical: Physical
        let trigger: Trigger
        let down: Bool
        let repeated: Bool
        if type == .keyDown || type == .keyUp {
            let raw = event.getIntegerValueField(.keyboardEventKeycode)
            guard let code = UInt16(exactly: raw) else { return false }
            let modifiers = event.flags.intersection(Trigger.keyModifiers).rawValue
            physical = .key(code)
            trigger = .key(code: code, modifiers: modifiers)
            down = type == .keyDown
            repeated = down && event.getIntegerValueField(.keyboardEventAutorepeat) != 0
            if handlesEmergencyShortcut, Trigger.isEmergencyKey(code, modifiers), down {
                if !repeated {
                    captured[physical] = .ignored
                    pause()
                }
                return true
            }
        } else if type.rawValue == 14, let media = HIDMonitor.mediaKey(event) {
            physical = .media(media.code)
            trigger = .media(code: media.code)
            down = media.pressed
            repeated = media.isRepeat
        } else {
            return false
        }

        return handle(trigger, physical: physical, down: down, repeated: repeated, modifiers: event.flags)
    }

    @discardableResult
    func handleHID(_ trigger: Trigger, pressed: Bool, modifiers: CGEventFlags = []) -> Bool {
        guard case .keyboardHID = trigger else { return false }
        return handle(trigger, physical: .hid(trigger), down: pressed, repeated: false, modifiers: modifiers)
    }

    func cancelHID(_ trigger: Trigger) {
        if case .direct(let combo)? = captured.removeValue(forKey: .hid(trigger)) { end(combo) }
        gestures.cancel(trigger)
    }

    private func handle(_ trigger: Trigger, physical: Physical, down: Bool, repeated: Bool,
                        modifiers: CGEventFlags) -> Bool {
        if !down {
            guard let previous = captured.removeValue(forKey: physical) else { return false }
            switch previous {
            case .direct(let combo): end(combo)
            case .timed(let original): _ = gestures.release(original)
            case .ignored: break
            }
            return true
        }
        if let previous = captured[physical] {
            if repeated, case .direct(let combo) = previous { send(combo, down: true, repeated: true) }
            return true
        }
        guard !repeated, trigger.isValid else { return false }
        if gestures.isLearning {
            if gestures.press(trigger, modifiers: modifiers) { captured[physical] = .timed(trigger) }
            return true
        }
        // O gravador local de atalhos e os controles da janela continuam acessíveis.
        guard store.config.enabled, frontApplication() != IPC.appBundleID else { return false }
        let mapped = store.actions(for: trigger, app: frontApplication())
        guard !mapped.isEmpty else { return false }
        if mapped.count == 1, case .shortcut(let combo)? = mapped[.click] {
            guard begin(combo) else { return false }
            captured[physical] = .direct(combo)
        } else if gestures.press(trigger, modifiers: modifiers) {
            captured[physical] = .timed(trigger)
        } else {
            return false
        }
        return true
    }

    private func send(_ combo: KeyCombo, down: Bool, repeated: Bool = false) {
        sendKey(combo.keyCode, CGEventFlags(rawValue: combo.modifiers), down, repeated)
    }
}
