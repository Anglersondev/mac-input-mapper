import MacInputMapperShared
import AppKit
import IOKit
import IOKit.hid
import IOKit.hidsystem

protocol PointerDriver: AnyObject {
    var applied: Bool? { get }
    func apply(_ settings: PointerSettings) -> String?
    func watchArrivals(_ onArrival: (() -> Void)?)
    func refreshConnection()
}

extension PointerDriver {
    var applied: Bool? { nil }
    func refreshConnection() {}
}

/// Reaplica os ajustes enquanto a sessão e os dispositivos terminam de carregar.
final class PointerManager {
    private let driver: PointerDriver
    private let scheduler: Scheduler
    private var settings = PointerSettings()
    private var observers: [(center: NotificationCenter, token: NSObjectProtocol)] = []
    private var reapplications: [ScheduledWork] = []
    private var sessionReapplications: [ScheduledWork] = []

    private(set) var report = ""
    private(set) var appliedMultiplier: Double?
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
            armSessionRecovery()
        }
    }

    /// Mouse novo ou reconectado. O serviço HID do mouse aparece um pouco depois do dispositivo,
    /// e o macOS ainda grava a velocidade padrão nele logo em seguida (no Bluetooth, às vezes
    /// vários segundos depois). Cada tentativa só grava se o valor lido for diferente.
    static let arrivalRetries: [TimeInterval] = [0.3, 1.5, 4.0, 8.0, 15.0]

    func reapplySoon() {
        guard settings.custom else { return }
        reapplications.forEach { $0.cancel() }
        reapplications = Self.arrivalRetries.map { delay in
            scheduler.schedule(after: delay) { [weak self] in self?.apply() }
        }
    }

    /// O WindowServer e os serviços HID podem terminar de subir depois do item de início.
    /// Reconecta imediatamente e tenta de novo por um intervalo limitado, sem timer permanente.
    private func armSessionRecovery() {
        guard settings.custom else { return }
        sessionReapplications.forEach { $0.cancel() }
        reapplySoon()
        sessionReapplications = [12.0, 25.0].map { delay in
            scheduler.schedule(after: delay) { [weak self] in
                self?.driver.refreshConnection()
                self?.apply()
            }
        }
    }

    func sessionDidResume() {
        guard settings.custom else { return }
        driver.refreshConnection()
        apply()
        armSessionRecovery()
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
        let summary = driver.apply(settings)
        let multiplier = settings.custom && !settings.acceleration && driver.applied == true
            ? PointerMath.multiplier(forSpeed: settings.speed) : nil
        guard summary != nil || multiplier != appliedMultiplier else { return }
        let changed = summary != report || multiplier != appliedMultiplier
        if let summary { report = summary }
        appliedMultiplier = multiplier
        guard changed else { return }
        onReport?()
    }

    private func startObserving() {
        let workspace = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didWakeNotification, NSWorkspace.screensDidWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
            let token = workspace.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in self?.sessionDidResume() }
            observers.append((workspace, token))
        }
        let distributed = DistributedNotificationCenter.default()
        let token = distributed.addObserver(
            forName: Notification.Name("com.apple.screenIsUnlocked"), object: nil, queue: .main
        ) { [weak self] _ in self?.sessionDidResume() }
        observers.append((distributed, token))
    }

    private func stopObserving() {
        reapplications.forEach { $0.cancel() }
        reapplications.removeAll()
        sessionReapplications.forEach { $0.cancel() }
        sessionReapplications.removeAll()
        driver.watchArrivals(nil)
        for (center, token) in observers { center.removeObserver(token) }
        observers.removeAll()
    }
}

/// Velocidade e aceleração do ponteiro, aplicadas direto no driver HID.
///
/// Applies pointer properties through the driver. Recovery uses bounded retries after login,
/// wake and device arrival.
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
    private(set) var applied: Bool?
    private typealias OpenEventStatus = @convention(c) () -> UInt32
    private typealias CloseEventStatus = @convention(c) (UInt32) -> Void
    private typealias SetCFTypeParameter = @convention(c) (UInt32, CFString, CFTypeRef) -> Int32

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

    private static let legacy: LegacyAPI? = {
        guard let a = load("NXOpenEventStatus", OpenEventStatus.self),
              let c = load("NXCloseEventStatus", CloseEventStatus.self),
              let b = load("IOHIDSetCFTypeParameter", SetCFTypeParameter.self)
        else { return nil }
        return LegacyAPI(open: a, close: c, set: b)
    }()

    private static let accelerationKeys = ["HIDMouseAcceleration", "HIDPointerAcceleration"] as [CFString]
    private static let resolutionKey = "HIDPointerResolution" as CFString

    private var eventStatus: UInt32 = 0
    private var touched = false
    private var touchedLegacy = false
    /// Resolução de cada mouse antes da primeira mudança, pelo ID do registro do IOKit.
    private var originalResolution: [UInt64: Int] = [:]
    private var arrivalPort: IONotificationPortRef?
    private var arrivalIterator: io_iterator_t = 0
    private var onArrival: (() -> Void)?

    deinit {
        watchArrivals(nil)
        closeConnections()
    }

    func refreshConnection() { closeConnections() }

    private func closeConnections() {
        if eventStatus != 0 {
            Self.legacy?.close(eventStatus)
            eventStatus = 0
        }
    }

    /// Um cliente novo a cada aplicação. O cliente simples não é agendado em run loop nem em
    /// fila, então não processa os avisos de serviço adicionado/removido: guardado entre uma
    /// aplicação e outra, ele continuava listando o serviço do mouse antigo e nunca via o do mouse
    /// reconectado. Criar um custa pouco e só acontece em mudança de ajuste, reconexão ou wake.
    private func copyServices() -> (client: IOHIDEventSystemClient, services: CFArray)? {
        let client: IOHIDEventSystemClient? = IOHIDEventSystemClientCreateSimpleClient(kCFAllocatorDefault)
        guard let client, let services = IOHIDEventSystemClientCopyServices(client) else { return nil }
        return (client, services)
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
        guard a == KERN_SUCCESS && r == KERN_SUCCESS else { return false }
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOHIDSystem"))
        guard service != 0 else { return false }
        defer { IOObjectRelease(service) }
        let parameters = IORegistryEntryCreateCFProperty(service, "HIDParameters" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? [String: Any]
        return (parameters?["HIDMouseAcceleration"] as? NSNumber)?.intValue == acceleration
            && (parameters?["HIDPointerResolution"] as? NSNumber)?.intValue == resolution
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
        if let connection = copyServices() {
            let services = connection.services
            defer { withExtendedLifetime(connection.client) {} }
            for i in 0 ..< CFArrayGetCount(services) {
                guard let raw = CFArrayGetValueAtIndex(services, i) else { continue }
                let object = Unmanaged<CFTypeRef>.fromOpaque(raw).takeUnretainedValue()
                guard CFGetTypeID(object) == IOHIDServiceClientGetTypeID() else { continue }
                let service = object as! IOHIDServiceClient
                guard isExternalMouse(service) else { continue }
                names.append(IOHIDServiceClientCopyProperty(service, kIOHIDProductKey as CFString) as? String ?? "mouse")
                let id = (IOHIDServiceClientGetRegistryID(service) as? NSNumber)?.uint64Value
                let current = intProperty(service, Self.resolutionKey)
                // A primeira leitura de cada mouse é a resolução dele. Se já estiver no nosso valor
                // (o Helper caiu e voltou), não dá para saber a original: fica a padrão.
                if custom, let id, originalResolution[id] == nil, let current, current != linearResolution {
                    originalResolution[id] = current
                }
                let resolution = linear
                    ? linearResolution
                    : (id.flatMap { originalResolution[$0] } ?? PointerMath.defaultResolution)

                var applied = true
                if Self.accelerationKeys.contains(where: { intProperty(service, $0) != accel }) {
                    let number = NSNumber(value: accel)
                    applied = Self.accelerationKeys.map { IOHIDServiceClientSetProperty(service, $0, number) }.contains(true)
                }
                let accelerationConfirmed = Self.accelerationKeys.contains { intProperty(service, $0) == accel }
                if current != resolution {
                    applied = IOHIDServiceClientSetProperty(service, Self.resolutionKey, NSNumber(value: resolution)) && applied
                }
                if !applied || !accelerationConfirmed || intProperty(service, Self.resolutionKey) != resolution { serviceOK = false }
            }
        } else {
            serviceOK = false
        }

        // Legacy global fallback runs only when a recognized external mouse rejects the per-device settings.
        let globalResolution = linear ? linearResolution : PointerMath.defaultResolution
        let needsFallback = custom && !serviceOK && !names.isEmpty
        let legacyOK = needsFallback || (!custom && touchedLegacy)
            ? setSystemPointer(acceleration: accel, resolution: globalResolution)
            : false
        if needsFallback { touchedLegacy = true }
        if !custom { touchedLegacy = false }
        touched = custom
        if !custom {
            originalResolution.removeAll()
            closeConnections()
        }
        let mice = names.isEmpty ? L("nenhum mouse externo encontrado", "no external mouse found") : names.joined(separator: ", ")
        applied = custom ? ((!names.isEmpty && serviceOK) || legacyOK) : nil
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
            CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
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

    private func intProperty(_ service: IOHIDServiceClient, _ key: CFString) -> Int? {
        (IOHIDServiceClientCopyProperty(service, key) as? NSNumber)?.intValue
    }

    private func isExternalMouse(_ service: IOHIDServiceClient) -> Bool {
        let page = UInt32(kHIDPage_GenericDesktop)
        let isPointing = IOHIDServiceClientConformsTo(service, page, UInt32(kHIDUsage_GD_Mouse)) != 0
            || IOHIDServiceClientConformsTo(service, page, UInt32(kHIDUsage_GD_Pointer)) != 0
        let isTouchpad = IOHIDServiceClientConformsTo(service, UInt32(kHIDPage_Digitizer), UInt32(kHIDUsage_Dig_TouchPad)) != 0
        let builtIn = (IOHIDServiceClientCopyProperty(service, "Built-In" as CFString) as? Bool) ?? false
        return isPointing && !isTouchpad && !builtIn
    }
}
