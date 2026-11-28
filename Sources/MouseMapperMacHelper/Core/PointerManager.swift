import MouseMapperMacShared
import AppKit
import IOKit
import IOKit.hid

/// Velocidade e aceleração do ponteiro, aplicadas direto no driver HID.
///
/// Não há event tap de movimento nem timer: o próprio macOS passa a mover o ponteiro com a curva
/// nova, então o custo em CPU é zero. O porém é que o sistema reaplica os valores dele quando o
/// mouse reconecta, o Mac acorda ou a tela é desbloqueada; por isso reaplicamos nesses momentos.
///
/// Dois caminhos, porque cada versão do macOS respeita um deles:
/// 1. por mouse, via IOHIDEventSystemClient (o mesmo que o `hidutil` usa);
/// 2. global, via IOHIDSystem (o mesmo que o painel de Mouse antigo usava).
///
/// Sem aceleração, a curva fica em 0 (linear) e a velocidade vem da resolução do ponteiro:
/// resolução menor = ponteiro mais rápido. Não usamos aceleração negativa, que no macOS deixa
/// o ponteiro lento e ignora a resolução.
///
/// Só mouses externos são tocados no caminho 1 (trackpads e dispositivos embutidos ficam de fora).
/// Cada valor só é gravado se for diferente do atual, e a resolução original de cada mouse é
/// guardada para ser devolvida ao desligar (antes, todos voltavam para 400 dpi).
final class PointerManager {
    private typealias CreateClient = @convention(c) (CFAllocator?) -> UnsafeMutableRawPointer?
    private typealias CopyServices = @convention(c) (UnsafeMutableRawPointer) -> Unmanaged<CFArray>?
    private typealias ConformsTo = @convention(c) (UnsafeRawPointer, UInt32, UInt32) -> UInt8
    private typealias CopyProperty = @convention(c) (UnsafeRawPointer, CFString) -> Unmanaged<CFTypeRef>?
    private typealias SetProperty = @convention(c) (UnsafeRawPointer, CFString, CFTypeRef) -> UInt8
    private typealias GetRegistryID = @convention(c) (UnsafeRawPointer) -> Unmanaged<CFTypeRef>?
    private typealias OpenEventStatus = @convention(c) () -> UInt32
    private typealias SetCFTypeParameter = @convention(c) (UInt32, CFString, CFTypeRef) -> Int32

    private struct API {
        let createClient: CreateClient
        let copyServices: CopyServices
        let conformsTo: ConformsTo
        let copyProperty: CopyProperty
        let setProperty: SetProperty
        /// Opcional: sem ela, a resolução original não é lembrada e volta ao padrão.
        let registryID: GetRegistryID?
    }

    private struct LegacyAPI {
        let open: OpenEventStatus
        let set: SetCFTypeParameter
    }

    private static let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW)

    private static func load<T>(_ name: String, _: T.Type) -> T? {
        guard let handle else { return nil }
        return dlsym(handle, name).map { unsafeBitCast($0, to: T.self) }
    }

    /// Funções do IOHIDEventSystemClient, carregadas em tempo de execução.
    private static let api: API? = {
        guard let a = load("IOHIDEventSystemClientCreateSimpleClient", CreateClient.self),
              let b = load("IOHIDEventSystemClientCopyServices", CopyServices.self),
              let c = load("IOHIDServiceClientConformsTo", ConformsTo.self),
              let d = load("IOHIDServiceClientCopyProperty", CopyProperty.self),
              let e = load("IOHIDServiceClientSetProperty", SetProperty.self)
        else { return nil }
        return API(createClient: a, copyServices: b, conformsTo: c, copyProperty: d, setProperty: e,
                   registryID: load("IOHIDServiceClientGetRegistryID", GetRegistryID.self))
    }()

    private static let legacy: LegacyAPI? = {
        guard let a = load("NXOpenEventStatus", OpenEventStatus.self),
              let b = load("IOHIDSetCFTypeParameter", SetCFTypeParameter.self)
        else { return nil }
        return LegacyAPI(open: a, set: b)
    }()

    private static let accelerationKeys = ["HIDMouseAcceleration", "HIDPointerAcceleration"] as [CFString]
    private static let resolutionKey = "HIDPointerResolution" as CFString

    private lazy var client: UnsafeMutableRawPointer? = Self.api?.createClient(kCFAllocatorDefault)
    private lazy var eventStatus: UInt32 = Self.legacy?.open() ?? 0
    private var touched = false
    private var settings = PointerSettings()
    private var observers: [NSObjectProtocol] = []
    private var reapplications: [ScheduledWork] = []
    private let scheduler: Scheduler = MainQueueScheduler()
    /// Resolução de cada mouse antes da primeira mudança, pelo ID do registro do IOKit.
    private var originalResolution: [UInt64: Int] = [:]
    private var arrivalPort: IONotificationPortRef?
    private var arrivalIterator: io_iterator_t = 0

    /// Resumo da última aplicação, mostrado na aba Ponteiro.
    private(set) var report = ""
    var onReport: (() -> Void)?

    init() {
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            observers.append(ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.reapplySoon() })
        }
        observers.append(DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main
        ) { [weak self] _ in self?.reapplySoon() })
    }

    func update(_ new: PointerSettings) {
        guard new != settings else { return }
        settings = new
        if !new.custom { cancelReapplications() }
        watchArrivals(new.custom)
        apply()
    }

    /// Mouse conectado ou acordado: o sistema pode demorar um pouco para reaplicar os valores dele,
    /// então aplicamos de novo logo depois e mais uma vez em seguida.
    func reapplySoon() {
        guard settings.custom else { return }
        cancelReapplications()
        for delay in [0.3, 1.5, 4.0] {
            reapplications.append(scheduler.schedule(after: delay) { [weak self] in self?.apply() })
        }
    }

    /// Devolve o controle ao macOS (ao sair do app).
    func restore() {
        var s = settings
        s.custom = false
        update(s)
    }

    private func cancelReapplications() {
        reapplications.forEach { $0.cancel() }
        reapplications.removeAll(keepingCapacity: true)
    }

    private func apply() {
        if !settings.custom && !touched { return }

        let custom = settings.custom
        let linear = custom && !settings.acceleration
        let acceleration = !custom
            ? PointerMath.systemAcceleration(from: UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["com.apple.mouse.scaling"])
            : (linear ? 0 : PointerMath.trackingAcceleration(forSpeed: settings.speed))
        let accel = PointerMath.fixed(acceleration)
        let linearResolution = PointerMath.linearResolution(forSpeed: settings.speed)

        // 1. Por mouse.
        var names: [String] = []
        var serviceOK = true
        if let api = Self.api, let client, let services = api.copyServices(client)?.takeRetainedValue() {
            for i in 0 ..< CFArrayGetCount(services) {
                guard let service = CFArrayGetValueAtIndex(services, i), isExternalMouse(service, api) else { continue }
                names.append(api.copyProperty(service, kIOHIDProductKey as CFString)
                    .flatMap { $0.takeRetainedValue() as? String } ?? "mouse")
                let id = api.registryID.flatMap { ($0(service)?.takeUnretainedValue() as? NSNumber)?.uint64Value }
                let current = intProperty(service, Self.resolutionKey, api)
                // A primeira leitura de cada mouse é a resolução dele. Se já estiver no nosso valor
                // (o Helper caiu e voltou), não dá para saber a original: fica a padrão.
                if custom, let id, originalResolution[id] == nil, let current, current != linearResolution {
                    originalResolution[id] = current
                }
                let resolution = linear
                    ? linearResolution
                    : (id.flatMap { originalResolution[$0] } ?? PointerMath.defaultResolution)

                var applied = true
                if Self.accelerationKeys.contains(where: { intProperty(service, $0, api) != accel }) {
                    let number = NSNumber(value: accel)
                    applied = Self.accelerationKeys.map { api.setProperty(service, $0, number) }.contains { $0 != 0 }
                }
                if current != resolution {
                    applied = api.setProperty(service, Self.resolutionKey, NSNumber(value: resolution)) != 0 && applied
                }
                if !applied || intProperty(service, Self.resolutionKey, api) != resolution { serviceOK = false }
            }
        } else {
            serviceOK = false
        }

        // 2. Global, para todos os mouses (a aceleração de mouse não mexe no trackpad).
        var legacyOK = false
        if let legacy = Self.legacy, eventStatus != 0 {
            let a = legacy.set(eventStatus, "HIDMouseAcceleration" as CFString, NSNumber(value: accel))
            // Alguns macOS guardam a resolução por mouse mas só leem a global; mandamos as duas.
            let globalResolution = linear ? linearResolution : PointerMath.defaultResolution
            let r = legacy.set(eventStatus, Self.resolutionKey, NSNumber(value: globalResolution))
            legacyOK = a == KERN_SUCCESS && r == KERN_SUCCESS
        }

        touched = custom
        if !custom { originalResolution.removeAll() }
        let mice = names.isEmpty ? L("nenhum mouse externo encontrado", "no external mouse found") : names.joined(separator: ", ")
        let summary = "\(mice) · " + L("driver", "driver") + ": \(serviceOK && !names.isEmpty ? "ok" : "–") · "
            + L("sistema", "system") + ": \(legacyOK ? "ok" : "–")"
        if report != summary {
            report = summary
            onReport?()
        }
    }

    // MARK: Mouse novo ou reconectado

    /// Avisos do IOKit de dispositivo HID conectado, ligados só enquanto o ajuste do ponteiro está
    /// ativo. Não dependem da Monitoração de Entrada (o monitor HID depende) e não custam nada
    /// enquanto nenhum dispositivo aparece.
    private func watchArrivals(_ on: Bool) {
        if !on {
            if arrivalIterator != 0 {
                IOObjectRelease(arrivalIterator)
                arrivalIterator = 0
            }
            if let port = arrivalPort {
                IONotificationPortDestroy(port)
                arrivalPort = nil
            }
            return
        }
        guard arrivalPort == nil, let port = IONotificationPortCreate(kIOMainPortDefault) else { return }
        arrivalPort = port
        if let source = IONotificationPortGetRunLoopSource(port)?.takeUnretainedValue() {
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .defaultMode)
        }
        let ctx = Unmanaged.passUnretained(self).toOpaque()
        var iterator: io_iterator_t = 0
        let result = IOServiceAddMatchingNotification(port, kIOFirstMatchNotification, IOServiceMatching(kIOHIDDeviceKey), { ctx, iterator in
            PointerManager.drain(iterator)
            guard let ctx else { return }
            Unmanaged<PointerManager>.fromOpaque(ctx).takeUnretainedValue().reapplySoon()
        }, ctx, &iterator)
        guard result == KERN_SUCCESS else { return }
        arrivalIterator = iterator
        // Esvaziar o iterador arma o aviso; os dispositivos que já estavam conectados não contam.
        Self.drain(iterator)
    }

    private static func drain(_ iterator: io_iterator_t) {
        var service = IOIteratorNext(iterator)
        while service != 0 {
            IOObjectRelease(service)
            service = IOIteratorNext(iterator)
        }
    }

    // MARK: Ajudantes

    private func intProperty(_ service: UnsafeRawPointer, _ key: CFString, _ api: API) -> Int? {
        (api.copyProperty(service, key)?.takeRetainedValue() as? NSNumber)?.intValue
    }

    private func isExternalMouse(_ service: UnsafeRawPointer, _ api: API) -> Bool {
        let page = UInt32(kHIDPage_GenericDesktop)
        let isPointing = api.conformsTo(service, page, UInt32(kHIDUsage_GD_Mouse)) != 0
            || api.conformsTo(service, page, UInt32(kHIDUsage_GD_Pointer)) != 0
        let isTouchpad = api.conformsTo(service, UInt32(kHIDPage_Digitizer), UInt32(kHIDUsage_Dig_TouchPad)) != 0
        let builtIn = (api.copyProperty(service, "Built-In" as CFString)?.takeRetainedValue() as? Bool) ?? false
        return isPointing && !isTouchpad && !builtIn
    }
}
