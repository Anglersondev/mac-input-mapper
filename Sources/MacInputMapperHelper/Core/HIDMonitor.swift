import AppKit
import MacInputMapperShared
import CoreGraphics
import Foundation
import IOKit
import IOKit.hid

/// Lê os valores HID dos mouses conectados, numa fila serial própria.
///
/// É isto que resolve mouses como o UGREEN vertical: quando o botão lateral chega como tecla de
/// mídia ou atalho de teclado, o macOS não gera clique de mouse nenhum, então um event tap sozinho
/// não consegue distinguir o botão do mouse de uma tecla de verdade. Aqui a gente vê de qual
/// dispositivo veio o sinal, avisa o motor de botões e procura um evento Quartz correspondente.
///
/// Custo: fora do diagnóstico, o IOKit só entrega valores das páginas de teclado e Consumer.
/// Movimento e rodinha (centenas de valores por segundo num mouse de 1000 Hz) nem chegam ao Helper.
final class HIDMonitor {
    enum Source { case mouse, keyboard }
    private let source: Source
    init(source: Source = .mouse) { self.source = source }
    struct Device: Identifiable, Hashable {
        /// ID do registro do IOKit: o mesmo enquanto o mouse estiver conectado, novo a cada reconexão.
        let id: UInt64
        let name: String
        let transport: String
        let vendorID: Int
        let productID: Int
    }

    /// Chamado na main thread: (gatilho, apertado, modificadores que o mouse mandou junto).
    var onTrigger: ((Trigger, Bool, CGEventFlags) -> Void)?
    /// Linhas de diagnóstico, na main thread. Só chamado com o diagnóstico ligado.
    var onRaw: ((String) -> Void)?
    var onDevicesChanged: (([Device]) -> Void)?
    var onTriggerCancelled: ((Trigger) -> Void)?
    var onOpenResult: ((IOReturn?) -> Void)?

    // Protegidos por `lock` (lidos pelo event tap na main thread).
    private let lock = NSLock()
    private var mapped: Set<Trigger> = []
    private var learning = false
    private var diagnostics = false
    private var correlation = HIDCorrelation()

    // Propriedade exclusiva da fila HID.
    private let queue = DispatchQueue(label: "MacInputMapper.HID", qos: .userInitiated)
    private var available = false
    private var cancelling = false
    private var restartAfterCancel = false
    /// O gerenciador atual recebe todos os valores (diagnóstico) ou só teclado e Consumer.
    private var receivesAllValues = false
    // Indexados por CFHash do IOHIDDevice, que é o que o callback de valores entrega.
    private var devices: [UInt: Device] = [:]
    private var modifiers: [UInt: CGEventFlags] = [:]
    private var held: [UInt: Set<Trigger>] = [:]
    private var manager: IOHIDManager?

    func setAvailable(_ on: Bool) {
        queue.async { [self] in
            available = on
            if on {
                if cancelling { restartAfterCancel = true } else { start() }
            } else {
                restartAfterCancel = false
                cancel()
            }
        }
    }

    private func cancel() {
        guard let manager, !cancelling else { return }
        cancelling = true
        IOHIDManagerCancel(manager)
    }

    private func start() {
        guard available, manager == nil else { return }
        let m = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matching: [[String: Int]] = source == .mouse ? [
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Mouse],
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Pointer],
        ] : [
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Keyboard],
            [kIOHIDDeviceUsagePageKey: kHIDPage_GenericDesktop, kIOHIDDeviceUsageKey: kHIDUsage_GD_Keypad],
            [kIOHIDDeviceUsagePageKey: kHIDPage_Consumer, kIOHIDDeviceUsageKey: kHIDUsage_Csmr_ConsumerControl],
        ]
        IOHIDManagerSetDeviceMatchingMultiple(m, matching as CFArray)

        lock.lock()
        receivesAllValues = diagnostics && source == .mouse
        lock.unlock()
        if !receivesAllValues {
            // Só o que pode virar gatilho. Botões comuns chegam pelo event tap, não por aqui.
            var values: [[String: Int]] = [
                [kIOHIDElementUsagePageKey: kHIDPage_Consumer],
            ]
            values.append([kIOHIDElementUsagePageKey: source == .mouse
                           ? kHIDPage_KeyboardOrKeypad : Int(Trigger.vendorConsumerPage)])
            IOHIDManagerSetInputValueMatchingMultiple(m, values as CFArray)
        }

        let ctx = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(m, { ctx, result, _, device in
            guard result == kIOReturnSuccess, let ctx else { return }
            Unmanaged<HIDMonitor>.fromOpaque(ctx).takeUnretainedValue().added(device)
        }, ctx)
        IOHIDManagerRegisterDeviceRemovalCallback(m, { ctx, _, _, device in
            guard let ctx else { return }
            Unmanaged<HIDMonitor>.fromOpaque(ctx).takeUnretainedValue().removed(device)
        }, ctx)
        IOHIDManagerRegisterInputValueCallback(m, { ctx, result, _, value in
            guard result == kIOReturnSuccess, let ctx else { return }
            Unmanaged<HIDMonitor>.fromOpaque(ctx).takeUnretainedValue().input(value)
        }, ctx)

        IOHIDManagerSetDispatchQueue(m, queue)
        IOHIDManagerSetCancelHandler(m) { [self] in
            guard let manager else { return }
            IOHIDManagerClose(manager, IOOptionBits(kIOHIDOptionsTypeNone))
            self.manager = nil
            cancelling = false
            let restarting = restartAfterCancel && available
            let cancelled = Set(held.values.flatMap { $0 })
            held.removeAll()
            modifiers.removeAll()
            devices.removeAll()
            lock.lock()
            correlation = HIDCorrelation()
            lock.unlock()
            // Num reinício (diagnóstico ligado/desligado), os mesmos mouses voltam em seguida:
            // publicar uma lista vazia no meio faria tudo parecer reconectado.
            if !restarting { publishDevices() }
            publishCancelled(cancelled)
            if !available { publishOpenResult(nil) }
            if restartAfterCancel {
                restartAfterCancel = false
                start()
            }
        }
        manager = m
        let result = IOHIDManagerOpen(m, IOOptionBits(kIOHIDOptionsTypeNone))
        IOHIDManagerActivate(m)
        if result != kIOReturnSuccess { cancel() }
        publishOpenResult(result)
    }

    private func publishOpenResult(_ result: IOReturn?) {
        DispatchQueue.main.async { [weak self] in self?.onOpenResult?(result) }
    }

    // MARK: Estado compartilhado com a main thread

    func setMapped(_ triggers: Set<Trigger>) {
        lock.lock()
        mapped = triggers
        lock.unlock()
    }

    func setLearning(_ on: Bool) {
        lock.lock(); learning = on; lock.unlock()
    }

    /// O diagnóstico precisa ver todas as páginas (botões, fabricante); fora dele, só teclado e
    /// Consumer. Trocar o filtro exige recriar o gerenciador, o que só acontece ao abrir ou
    /// fechar a aba de diagnóstico.
    func setDiagnostics(_ on: Bool) {
        lock.lock()
        let changed = diagnostics != on
        diagnostics = on
        lock.unlock()
        guard changed else { return }
        queue.async { [self] in
            guard manager != nil, receivesAllValues != (on && source == .mouse) else { return }
            restartAfterCancel = true
            cancel()
        }
    }

    /// O evento passa intacto se não houver um sinal HID correspondente já observado.
    func shouldSuppress(_ type: CGEventType, _ event: CGEvent) -> Bool {
        let signal: HIDCorrelation.Signal
        let pressed: Bool
        var isRepeat = false
        switch type {
        case .keyDown, .keyUp:
            signal = .key(event.getIntegerValueField(.keyboardEventKeycode))
            pressed = type == .keyDown
            isRepeat = pressed && event.getIntegerValueField(.keyboardEventAutorepeat) != 0
        default:
            switch type.rawValue {
            case 14:
                guard let media = Self.mediaKey(event) else { return false }
                signal = .media(media.code)
                pressed = media.pressed
                isRepeat = media.isRepeat
            case 31:
                signal = .swipe
                pressed = true
            default:
                return false
            }
        }
        let time = HostTime.eventNanoseconds(event.timestamp, nowTicks: mach_absolute_time())
        lock.lock()
        defer { lock.unlock() }
        return correlation.consume(signal, pressed: pressed, isRepeat: isRepeat, time: time)
    }

    static func mediaKey(_ event: CGEvent) -> (code: Int, pressed: Bool, isRepeat: Bool)? {
        guard let ns = NSEvent(cgEvent: event), ns.subtype.rawValue == 8 else { return nil }
        let state = (ns.data1 & 0xFF00) >> 8
        guard state == 0x0A || state == 0x0B else { return nil }
        return ((ns.data1 & 0xFFFF_0000) >> 16, state == 0x0A, ns.data1 & 0x1 != 0)
    }

    // MARK: Callbacks HID

    private func prop(_ d: IOHIDDevice, _ key: String) -> Any? {
        IOHIDDeviceGetProperty(d, key as CFString)
    }

    private static func registryID(_ device: IOHIDDevice) -> UInt64 {
        var id: UInt64 = 0
        let service = IOHIDDeviceGetService(device)
        if service != 0, IORegistryEntryGetRegistryEntryID(service, &id) == KERN_SUCCESS { return id }
        return UInt64(CFHash(device))
    }

    private func added(_ device: IOHIDDevice) {
        let key = CFHash(device)
        if source == .mouse {
            guard (prop(device, "Built-In") as? Bool) != true else { return }
        } else {
            // Um mouse pode anunciar uma coleção de teclado e Consumer no mesmo dispositivo.
            // Ele continua pertencendo exclusivamente ao monitor de mouse.
            guard !IOHIDDeviceConformsTo(device, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Mouse)),
                  !IOHIDDeviceConformsTo(device, UInt32(kHIDPage_GenericDesktop), UInt32(kHIDUsage_GD_Pointer)) else { return }
        }
        devices[key] = Device(
            id: Self.registryID(device),
            name: prop(device, kIOHIDProductKey) as? String ?? L("Dispositivo sem nome", "Unnamed device"),
            transport: prop(device, kIOHIDTransportKey) as? String ?? "?",
            vendorID: prop(device, kIOHIDVendorIDKey) as? Int ?? 0,
            productID: prop(device, kIOHIDProductIDKey) as? Int ?? 0)
        publishDevices()
    }

    private func removed(_ device: IOHIDDevice) {
        let key = CFHash(device)
        guard devices.removeValue(forKey: key) != nil else { return }
        modifiers[key] = nil
        if let triggers = held.removeValue(forKey: key) {
            lock.lock()
            for trigger in triggers { correlation.forget(trigger) }
            lock.unlock()
            publishCancelled(triggers.filter { trigger in !held.values.contains { $0.contains(trigger) } })
        }
        publishDevices()
    }

    private func publishCancelled(_ triggers: Set<Trigger>) {
        guard !triggers.isEmpty else { return }
        DispatchQueue.main.async { [weak self] in
            for trigger in triggers { self?.onTriggerCancelled?(trigger) }
        }
    }

    private func publishDevices() {
        let list = devices.values.sorted { ($0.name, $0.id) < ($1.name, $1.id) }
        DispatchQueue.main.async { [weak self] in self?.onDevicesChanged?(list) }
    }

    private func input(_ value: IOHIDValue) {
        let element = IOHIDValueGetElement(value)
        let page = IOHIDElementGetUsagePage(element)
        if page == UInt32(kHIDPage_GenericDesktop) { return } // movimento e roda
        let key = CFHash(IOHIDElementGetDevice(element))
        guard let device = devices[key] else { return }
        let usage = IOHIDElementGetUsage(element)
        let v = IOHIDValueGetIntegerValue(value)
        let pressed = v != 0

        switch page {
        case UInt32(kHIDPage_Button):
            raw(device, String(format: L("HID  botão %u %@  (página 0x09, o macOS entrega como clique)", "HID  button %u %@  (page 0x09, macOS delivers it as a click)"), usage, pressed ? "↓" : "↑"))
            return
        case Trigger.keyboardPage:
            if let flag = KeyNames.modifierFlag(forUsage: usage) {
                if pressed {
                    modifiers[key, default: []].insert(flag)
                } else {
                    modifiers[key]?.remove(flag)
                }
                raw(device, L("HID  modificador", "HID  modifier") + " \(KeyNames.symbols(for: flag)) \(pressed ? "↓" : "↑")  (" + L("página", "page") + " 0x07)")
                return
            }
            if usage < 4 || usage > 0xFFFF { return }
        case Trigger.consumerPage:
            if usage == 0x238 { return } // AC Pan (roda horizontal)
        case Trigger.vendorConsumerPage where source == .keyboard:
            // Apenas a página de teclas de ação; relatórios HID++ de bateria/configuração
            // não são teclas e nunca devem disparar mapeamentos.
            if !(1 ... 0x2FF).contains(usage) { return }
        default:
            raw(device, String(format: L("HID  página 0x%04X uso 0x%04X valor %ld  (sinal do fabricante)", "HID  page 0x%04X usage 0x%04X value %ld  (manufacturer signal)"), page, usage, v))
            return
        }

        let trigger = source == .mouse ? Trigger.hid(page: page, usage: usage)
            : Trigger.keyboardHID(page: page, usage: usage)
        guard trigger.isValid else { return }
        if source == .keyboard, trigger.canonical != trigger {
            // Volume/reprodução/brilho chegam por Quartz em qualquer marca. Deixe o
            // KeyRemapper tratar a identidade .media; disparar também por HID causaria
            // duas ações e uma gravação dependente da ordem de chegada dos callbacks.
            raw(device, "HID  \(pressed ? "↓" : "↑")  → \(trigger.canonical.title) (macOS)")
            return
        }
        let mods = modifiers[key] ?? []
        if page == Trigger.keyboardPage && KeyNames.isTextUsage(usage) && mods.subtracting(.maskShift).isEmpty {
            // Pode ser digitação num teclado que divide o receptor com o mouse: não vai para o log.
            raw(device, String(format: L("HID  tecla de texto %@  (oculta por privacidade; use Detectar botão)", "HID  text key %@  (hidden for privacy; use Detect button)"), pressed ? "↓" : "↑"))
        } else {
            raw(device, String(format: L("HID  página 0x%04X uso 0x%04X %@  → %@", "HID  page 0x%04X usage 0x%04X %@  → %@"), page, usage, pressed ? "↓" : "↑", trigger.title))
        }

        let wasHeld = held[key]?.contains(trigger) ?? false
        guard pressed != wasHeld else { return }

        lock.lock()
        if pressed && !learning && !mapped.contains(trigger) {
            lock.unlock()
            return
        }
        let time = HostTime.nanoseconds(fromTicks: IOHIDValueGetTimeStamp(value))
        correlation.record(trigger, pressed: pressed, time: time)
        lock.unlock()

        if pressed {
            let alreadyHeld = held.values.contains { $0.contains(trigger) }
            held[key, default: []].insert(trigger)
            guard !alreadyHeld else { return }
        } else {
            held[key]?.remove(trigger)
            if held[key]?.isEmpty == true { held[key] = nil }
            guard !held.values.contains(where: { $0.contains(trigger) }) else { return }
        }

        DispatchQueue.main.async { [weak self] in self?.onTrigger?(trigger, pressed, mods) }
    }

    private func raw(_ device: Device, _ text: @autoclosure () -> String) {
        lock.lock()
        let on = diagnostics
        lock.unlock()
        guard on else { return }
        let line = "[\(device.name)] \(text())"
        DispatchQueue.main.async { [weak self] in self?.onRaw?(line) }
    }
}
