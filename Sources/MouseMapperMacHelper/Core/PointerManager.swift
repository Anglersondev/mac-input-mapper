import MouseMapperMacShared
import AppKit
import IOKit
import IOKit.hid

protocol PointerDriver: AnyObject {
    func apply(_ settings: PointerSettings) -> String?
    func watchArrivals(_ onArrival: (() -> Void)?)
}

/// Reaplica os ajustes enquanto a sessão e os dispositivos terminam de carregar.
final class PointerManager {
    private let driver: PointerDriver
    private let scheduler: Scheduler
    private var settings = PointerSettings()
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    private var reapplications: [ScheduledWork] = []
    private var loginReapplication: ScheduledWork?

    private(set) var report = ""
    var onReport: (() -> Void)?

    init(driver: PointerDriver = HIDPointerDriver(), scheduler: Scheduler = MainQueueScheduler()) {
        self.driver = driver
        self.scheduler = scheduler
    }

    deinit { stopObserving() }

    func update(_ new: PointerSettings) {
        guard new != settings else { return }
        let wasCustom = settings.custom
        settings = new
        if wasCustom && !new.custom { stopObserving() }
        apply()
        if new.custom && !wasCustom {
            startObserving()
            reapplySoon()
            // No login, o macOS e os mouses Bluetooth podem restaurar o padrão depois dos avisos.
            loginReapplication = scheduler.schedule(after: 12) { [weak self] in
                self?.loginReapplication = nil
                self?.apply()
            }
        }
    }

    func reapplySoon() {
        guard settings.custom else { return }
        reapplications.forEach { $0.cancel() }
        reapplications = [0.3, 1.5, 4.0].map { delay in
            scheduler.schedule(after: delay) { [weak self] in self?.apply() }
        }
    }

    func restore() {
        var systemSettings = settings
        systemSettings.custom = false
        update(systemSettings)
    }

    private func apply() {
        if settings.custom {
            driver.watchArrivals { [weak self] in self?.reapplySoon() }
        }
        guard let summary = driver.apply(settings), summary != report else { return }
        report = summary
        onReport?()
    }

    private func startObserving() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            let token = workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.reapplySoon() }
            observers.append((workspace, token))
        }
        let distributed = DistributedNotificationCenter.default()
        let token = distributed.addObserver(
            forName: Notification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main
        ) { [weak self] _ in self?.reapplySoon() }
        observers.append((distributed, token))
    }

    private func stopObserving() {
        reapplications.forEach { $0.cancel() }
        reapplications.removeAll()
        loginReapplication?.cancel()
        loginReapplication = nil
        driver.watchArrivals(nil)
        for (center, token) in observers { center.removeObserver(token) }
        observers.removeAll()
    }
}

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
private final class HIDPointerDriver: PointerDriver {
    private typealias CreateClient = @convention(c) (CFAllocator?) -> UnsafeMutableRawPointer?
    private typealias CopyServices = @convention(c) (UnsafeMutableRawPointer) -> Unmanaged<CFArray>?
    private typealias ConformsTo = @convention(c) (UnsafeRawPointer, UInt32, UInt32) -> UInt8
    private typealias CopyProperty = @convention(c) (UnsafeRawPointer, CFString) -> Unmanaged<CFTypeRef>?
    private typealias SetProperty = @convention(c) (UnsafeRawPointer, CFString, CFTypeRef) -> UInt8
    private typealias GetRegistryID = @convention(c) (UnsafeRawPointer) -> Unmanaged<CFTypeRef>?
    private typealias OpenEventStatus = @convention(c) () -> UInt32
    private typealias CloseEventStatus = @convention(c) (UInt32) -> Void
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
        let close: CloseEventStatus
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
              let c = load("NXCloseEventStatus", CloseEventStatus.self),
              let b = load("IOHIDSetCFTypeParameter", SetCFTypeParameter.self)
        else { return nil }
        return LegacyAPI(open: a, close: c, set: b)
    }()

    private static let accelerationKeys = ["HIDMouseAcceleration", "HIDPointerAcceleration"] as [CFString]
    private static let resolutionKey = "HIDPointerResolution" as CFString

    private var client: UnsafeMutableRawPointer?
    private var eventStatus: UInt32 = 0
    private var touched = false
    /// Resolução de cada mouse antes da primeira mudança, pelo ID do registro do IOKit.
    private var originalResolution: [UInt64: Int] = [:]
    private var arrivalPort: IONotificationPortRef?
    private var arrivalIterator: io_iterator_t = 0
    private var onArrival: (() -> Void)?

    deinit {
        watchArrivals(nil)
        closeConnections()
    }

    private func closeConnections() {
        if let client {
            Unmanaged<CFTypeRef>.fromOpaque(client).release()
            self.client = nil
        }
        if eventStatus != 0 {
            Self.legacy?.close(eventStatus)
            eventStatus = 0
        }
    }

    private func copyServices(using api: API) -> CFArray? {
        // Uma abertura antes de o HID estar pronto não invalida as próximas tentativas.
        if client == nil { client = api.createClient(kCFAllocatorDefault) }
        guard let client else { return nil }
        if let services = api.copyServices(client)?.takeRetainedValue() { return services }
        Unmanaged<CFTypeRef>.fromOpaque(client).release()
        self.client = nil
        return nil
    }

    private func setSystemPointer(acceleration: Int, resolution: Int) -> Bool {
        guard let legacy = Self.legacy else { return false }
        if eventStatus == 0 { eventStatus = legacy.open() }
        guard eventStatus != 0 else { return false }
        let a = legacy.set(eventStatus, "HIDMouseAcceleration" as CFString, NSNumber(value: acceleration))
        let r = legacy.set(eventStatus, Self.resolutionKey, NSNumber(value: resolution))
        if a != KERN_SUCCESS && r != KERN_SUCCESS {
            legacy.close(eventStatus)
            eventStatus = 0
        }
        return a == KERN_SUCCESS && r == KERN_SUCCESS
    }

    func apply(_ settings: PointerSettings) -> String? {
        guard settings.custom || touched else { return nil }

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
        if let api = Self.api, let services = copyServices(using: api) {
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
        // Alguns macOS guardam a resolução por mouse mas só leem a global; mandamos as duas.
        let globalResolution = linear ? linearResolution : PointerMath.defaultResolution
        let legacyOK = setSystemPointer(acceleration: accel, resolution: globalResolution)

        touched = custom
        if !custom {
            originalResolution.removeAll()
            closeConnections()
        }
        let mice = names.isEmpty ? L("nenhum mouse externo encontrado", "no external mouse found") : names.joined(separator: ", ")
        return "\(mice) · " + L("driver", "driver") + ": \(serviceOK && !names.isEmpty ? "ok" : "–") · "
            + L("sistema", "system") + ": \(legacyOK ? "ok" : "–")"
    }

    // MARK: Mouse novo ou reconectado

    /// Avisos do IOKit de dispositivo HID conectado, ligados só enquanto o ajuste do ponteiro está
    /// ativo. Não dependem da Monitoração de Entrada (o monitor HID depende) e não custam nada
    /// enquanto nenhum dispositivo aparece.
    func watchArrivals(_ onArrival: (() -> Void)?) {
        self.onArrival = onArrival
        if onArrival == nil {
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
            HIDPointerDriver.drain(iterator)
            guard let ctx else { return }
            Unmanaged<HIDPointerDriver>.fromOpaque(ctx).takeUnretainedValue().onArrival?()
        }, ctx, &iterator)
        guard result == KERN_SUCCESS else {
            watchArrivals(nil)
            return
        }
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
