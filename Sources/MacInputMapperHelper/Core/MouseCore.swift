import AppKit
import MacInputMapperShared

/// Liga as peças: event taps, monitor HID, motor de botões, rolagem e ponteiro.
///
/// Cada tap fica ligado somente quando necessário:
/// - `buttonTap`: botões extras. Só quando algum botão tem ação (ou na detecção e no diagnóstico).
/// - `scrollTap`: rodinha, somente quando uma opção de rolagem está ativa.
/// - `keyTap`: teclado, teclas de mídia e gestos. Só quando algum botão do mouse chega como
///   tecla/mídia (ou no modo de detecção), para não passar cada tecla digitada pelo app à toa.
/// - `motionTap`: movimento do ponteiro. Só enquanto um botão com gesto de arrastar está apertado.
final class MouseCore {
    static let shared = MouseCore()

    let store = ConfigStore(saveDelay: 0.15)
    let hid = HIDMonitor()
    let keyboardHID = HIDMonitor(source: .keyboard)
    let scroll = ScrollEngine()
    let pointer = PointerManager()
    let pageZoom = PageZoom(environment: .live)
    let buttons: ButtonEngine
    let keyboard: KeyRemapper

    private(set) var running = false
    private(set) var learning = false
    private var learningTimeout: DispatchWorkItem?
    private(set) var devices: [HIDMonitor.Device] = []

    var diagnosticsOn = false {
        didSet {
            guard diagnosticsOn != oldValue else { return }
            hid.setDiagnostics(diagnosticsOn)
            keyboardHID.setDiagnostics(diagnosticsOn)
            if !diagnosticsOn {
                diagnosticFlush?.cancel()
                diagnosticFlush = nil
                diagnosticLines.removeAll(keepingCapacity: true)
            }
            updateButtonTap()
            updateKeyTap()
        }
    }

    private let emergency = EmergencyHotKey()
    private let keyboardDisconnect = KeyboardDisconnectWatch()
    private var buttonTap: EventTap!
    private var scrollTap: EventTap!
    private var keyTap: EventTap!
    private var motionTap: EventTap!
    private var accessibility = false
    private var windowAccess = false
    private var inputMonitoring = false
    private var hidResult: IOReturn?
    private var keyboardHIDResult: IOReturn?
    private let helperBuild = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
    private var hidReady: Bool { inputMonitoring && hidResult == kIOReturnSuccess }
    private var keyboardHIDReady: Bool { inputMonitoring && keyboardHIDResult == kIOReturnSuccess }
    var permissionsNeedAttention: Bool { !running || !hidReady || !keyboardHIDReady }
    private let channel = IPCChannel(role: .helper)
    private var settingsConnected = false
    private var settingsExitObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?
    private var sleepObserver: NSObjectProtocol?
    private var accessibilityObserver: NSObjectProtocol?
    private var diagnosticLines: [String] = []
    private var diagnosticFlush: DispatchWorkItem?

    private init() {
        keyboard = KeyRemapper(store: store)
        buttons = ButtonEngine(environment: .init(
            actions: { [store] trigger, app in store.actions(for: trigger, app: app) },
            frontApp: { FrontApp.bundleID },
            doubleClickInterval: { NSEvent.doubleClickInterval },
            perform: { ActionRunner.perform($0) },
            passthrough: { ActionRunner.passthrough($0, modifiers: $1) },
            replayPress: { ActionRunner.mouseDown(button: $0, at: $1) },
            scheduler: MainQueueScheduler()))

        buttonTap = EventTap(types: [
            CGEventType.otherMouseDown.rawValue, CGEventType.otherMouseUp.rawValue,
            CGEventType.otherMouseDragged.rawValue,
        ]) { [unowned self] type, event in self.handleButtonTap(type, event) }

        scrollTap = EventTap(types: [CGEventType.scrollWheel.rawValue]) { [unowned self] _, event in
            self.pageZoom.handleScroll(event) ? nil : self.scroll.handle(event)
        }

        keyTap = EventTap(types: [
            CGEventType.keyDown.rawValue, CGEventType.keyUp.rawValue,
            14, 31, // tecla de mídia e swipe
        ]) { [unowned self] type, event in self.handleKeyTap(type, event) }

        motionTap = EventTap(types: [
            CGEventType.mouseMoved.rawValue, CGEventType.leftMouseDragged.rawValue, CGEventType.rightMouseDragged.rawValue,
        ], listenOnly: true) { [unowned self] _, event in
            self.buttons.move(dx: event.getDoubleValueField(.mouseEventDeltaX), dy: event.getDoubleValueField(.mouseEventDeltaY))
            return event
        }

        keyTap.onDisabled = { [weak self] in self?.clearKeyboardState() }
        buttonTap.onDisabled = { [weak self] in self?.buttons.forgetAll() }
        scrollTap.onDisabled = { [weak self] in self?.scroll.reset() }
        pageZoom.diagnose = { [weak self] text in
            guard let self, self.diagnosticsOn else { return }
            self.log(text())
        }
        pageZoom.onZoomedChange = { [weak self] in
            DispatchQueue.main.async { self?.updateKeyTap() }
        }
        motionTap.onDisabled = { [weak self] in self?.buttons.forgetAll() }

        hid.onTrigger = { [unowned self] trigger, pressed, modifiers in
            if pressed {
                guard self.accessibility, self.hidReady, self.store.config.enabled || self.buttons.isLearning else { return }
                _ = self.buttons.press(trigger, modifiers: modifiers)
            } else {
                _ = self.buttons.release(trigger)
            }
        }
        hid.onTriggerCancelled = { [unowned self] in self.buttons.cancel($0) }
        hid.onOpenResult = { [unowned self] result in
            self.hidResult = self.inputMonitoring ? result : nil
            self.updateKeyTap()
            self.postStatus()
        }
        hid.onRaw = { [unowned self] text in self.log(text) }
        keyboardHID.onTrigger = { [unowned self] trigger, pressed, modifiers in
            guard self.accessibility, self.keyboardHIDReady else { return }
            _ = self.keyboard.handleHID(trigger, pressed: pressed, modifiers: modifiers)
            self.updateKeyTap()
        }
        keyboardHID.onTriggerCancelled = { [unowned self] trigger in
            self.keyboard.cancelHID(trigger)
            self.updateKeyTap()
        }
        keyboardHID.onOpenResult = { [unowned self] result in
            self.keyboardHIDResult = self.inputMonitoring ? result : nil
            self.updateKeyTap()
            self.postStatus()
        }
        keyboardHID.onRaw = { [unowned self] text in self.log(text) }
        hid.onDevicesChanged = { [unowned self] list in
            // Mouse novo ou reconectado (ex.: Bluetooth depois de dormir): o macOS volta a velocidade padrão.
            let previous = Set(self.devices.map(\.id))
            if list.contains(where: { !previous.contains($0.id) }) { self.pointer.reapplySoon() }
            self.devices = list
            self.postStatus()
        }

        buttons.onLearningChange = { [unowned self] on in
            self.hid.setLearning(on)
            self.learningChanged()
        }
        keyboard.gestures.onLearningChange = { [unowned self] on in
            self.keyboardHID.setLearning(on)
            self.learningChanged()
        }
        buttons.onDragTrackingChange = { [unowned self] on in
            if on && self.accessibility { self.motionTap.start() }
            self.motionTap.setEnabled(on)
        }

        store.onChange = { [unowned self] in self.applyConfig() }
        pointer.onReport = { [unowned self] in self.postStatus() }
    }

    private func learningChanged() {
        learning = buttons.isLearning || keyboard.gestures.isLearning
        if !learning {
            learningTimeout?.cancel()
            learningTimeout = nil
        }
        updateButtonTap()
        updateKeyTap()
        postStatus()
    }

    private func stopLearning() {
        buttons.learnHandler = nil
        keyboard.gestures.learnHandler = nil
    }

    // MARK: Ciclo de vida

    func start() {
        keyboard.handlesEmergencyShortcut = !emergency.start { [weak self] in
            self?.keyboard.pause()
        }
        FrontApp.startObserving { [unowned self] in self.updateKeyTap() }
        refreshPermissions()
        applyConfig()
        settingsExitObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main
        ) { [unowned self] note in
            guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
                  app.bundleIdentifier == IPC.appBundleID,
                  NSRunningApplication.runningApplications(withBundleIdentifier: IPC.appBundleID).isEmpty
            else { return }
            self.stopLearning()
            self.diagnosticsOn = false
        }
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in self?.refreshPermissions() }
        // As solturas não chegam durante o repouso: nada pode ficar "apertado" na volta.
        sleepObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.willSleepNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.buttons.forgetAll()
            self?.keyboard.reset(keepPhysicalReleases: false)
            self?.updateKeyTap()
            self?.scroll.reset()
            self?.pageZoom.forget()
        }
        // O macOS avisa quando a lista de Acessibilidade muda. Sem isso, uma permissão revogada
        // com a janela de ajustes fechada só era percebida no próximo repouso.
        accessibilityObserver = DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name("com.apple.accessibility.api"), object: nil, queue: .main
        ) { [weak self] _ in
            // O TCC grava a mudança logo depois de avisar.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self?.refreshPermissions() }
        }
        store.onSaved = { [weak self] in self?.channel.send(.configChanged) }
        channel.onMessage = { [weak self] kind, info in
            guard let self else { return }
            if kind == .configChanged {
                self.store.reload()
            } else if kind == .command, let raw = info["cmd"] as? String, let cmd = IPC.Command(rawValue: raw) {
                self.handle(cmd)
            }
        }
        channel.onConnection = { [weak self] connected in
            guard let self else { return }
            self.settingsConnected = connected
            if connected {
                self.store.reload()
                self.refreshPermissions()
            } else {
                self.stopLearning()
                self.diagnosticsOn = false
            }
        }
        channel.start()
    }

    private func clearKeyboardState() {
        keyboard.reset(keepPhysicalReleases: false)
        DispatchQueue.main.async { [weak self] in self?.updateKeyTap() }
    }

    func stop() {
        hid.setAvailable(false)
        keyboardHID.setAvailable(false)
        emergency.stop()
        keyboardDisconnect.stop()
        keyboard.reset(keepPhysicalReleases: false)
        buttons.forgetAll()
        keyTap.stop()
        buttonTap.stop()
        motionTap.stop()
        scrollTap.stop()
        pointer.restore()
        channel.stop()
        store.flush()
    }

    private func handle(_ cmd: IPC.Command) {
        switch cmd {
        case .status:
            refreshPermissions()
        case .learnStart, .learnKeyboard:
            stopLearning()
            let timeout = DispatchWorkItem { [weak self] in self?.stopLearning() }
            learningTimeout = timeout
            DispatchQueue.main.asyncAfter(deadline: .now() + 30, execute: timeout)
            let target = cmd == .learnKeyboard ? keyboard.gestures : buttons
            target.learnHandler = { trigger in
                if let data = try? JSONEncoder().encode(trigger), let json = String(data: data, encoding: .utf8) {
                    self.channel.send(.learned, ["trigger": json])
                }
            }
        case .learnStop:
            stopLearning()
        case .diagnosticsOn:
            diagnosticsOn = true
        case .diagnosticsOff:
            diagnosticsOn = false
        case .requestRemapping:
            Permissions.requestRemapping()
        case .requestInputMonitoring:
            Permissions.requestInputMonitoring()
        case .reapplyPointer:
            store.reload()
            pointer.sessionDidResume()
            postStatus()
        case .quit:
            NSApp.terminate(nil)
        }
    }

    /// Reage a permissões novas (o app de ajustes pergunta enquanto está aberto).
    func refreshPermissions() {
        accessibility = Permissions.remapping
        windowAccess = Permissions.windowAccess
        let monitoring = Permissions.inputMonitoring
        let monitoringChanged = monitoring != inputMonitoring
        inputMonitoring = monitoring
        if !monitoring { hidResult = nil; keyboardHIDResult = nil }
        if monitoringChanged || (monitoring && !hidReady) {
            hid.setAvailable(monitoring)
        }
        if monitoringChanged || (monitoring && !keyboardHIDReady) {
            keyboardHID.setAvailable(monitoring)
        }
        if accessibility {
            running = buttonTap.start()
            updateButtonTap()
        } else {
            buttonTap.stop()
            motionTap.stop()
            buttons.reset()
            buttons.clearNativePresses()
            keyboard.reset(keepPhysicalReleases: false)
            running = false
        }
        updateScrollTap()
        updateKeyTap()
        postStatus()
    }

    private func postStatus() {
        // Ninguém escutando: não espalha nomes de dispositivos pela sessão à toa.
        guard settingsConnected else { return }
        var s = IPC.Status()
        s.running = running
        s.accessibility = accessibility
        s.windowAccess = windowAccess
        s.inputMonitoring = inputMonitoring
        s.hidReady = hidReady
        s.specialKeysReady = keyboardHIDReady
        s.hidError = [hidResult, keyboardHIDResult].compactMap { $0 }.first { $0 != kIOReturnSuccess }
        s.helperBuild = helperBuild
        s.learning = learning
        s.memoryMB = Self.memoryFootprintMB()
        s.pointerReport = pointer.report
        s.pointerAppliedMultiplier = pointer.appliedMultiplier
        s.devices = devices.map {
            let name = $0.name.replacingOccurrences(of: "|", with: "/")
            return "\(name)|\($0.transport)|\(String(format: "%04X:%04X", $0.vendorID, $0.productID))"
        }
        channel.send(.status, s.userInfo)
    }

    private func applyConfig() {
        let config = store.config
        scroll.update(config.scroll)
        pageZoom.apply(config.scroll, active: config.enabled)
        var pointerSettings = config.pointer
        if !config.enabled { pointerSettings.custom = false }
        pointer.update(pointerSettings)
        if !config.enabled {
            buttons.reset()
            keyboard.reset(keepPhysicalReleases: true)
        }
        updateButtonTap()
        updateScrollTap()
        updateKeyTap()
    }

    /// O tap de botões fica criado (é por ele que sabemos que a Acessibilidade funciona), mas só
    /// habilitado quando há algo a fazer com os botões, ou um aperto engolido esperando a soltura.
    private var buttonTapWanted: Bool {
        buttons.isLearning || diagnosticsOn || (store.config.enabled && store.hasButtonMappings) || !buttons.isIdle
    }

    private func updateButtonTap() {
        guard accessibility, running else { return }
        buttonTap.setEnabled(buttonTapWanted)
    }

    private func updateScrollTap() {
        let settings = store.config.scroll
        if accessibility && store.config.enabled
            && (settings.smooth || settings.reverse || settings.speed != 1 || settings.pageZoom) {
            scrollTap.start()
        } else {
            scrollTap.stop()
            scroll.reset()
        }
    }

    private func updateKeyTap() {
        let mapped = accessibility && store.config.enabled ? store.hidTriggers(for: FrontApp.bundleID) : []
        hid.setMapped(mapped.filter { !$0.isKeyboard })
        keyboardHID.setMapped(FrontApp.bundleID == IPC.appBundleID ? [] : mapped.filter(\.isKeyboard))
        let enabled = store.config.enabled
        let keyboardRules = enabled && store.index.hasKeyboardMappings
        let fallbackEmergency = enabled && keyboard.handlesEmergencyShortcut
        let wantsKeyboard = keyboardRules || fallbackEmergency || (hidReady && !mapped.isEmpty)
            || keyboard.gestures.isLearning || keyboard.hasCapturedKeys || pageZoom.isZoomed
        if accessibility && keyboardRules {
            keyboardDisconnect.start { [weak self] in self?.clearKeyboardState() }
        } else {
            keyboardDisconnect.stop()
        }
        if accessibility && (wantsKeyboard || diagnosticsOn || (hidReady && buttons.isLearning)) {
            keyTap.start()
            keyTap.setEnabled(true)
        } else {
            keyTap.setEnabled(false)
            if !accessibility { keyTap.stop() }
        }
    }

    // MARK: Handlers dos taps (main thread)

    private func handleButtonTap(_ type: CGEventType, _ event: CGEvent) -> CGEvent? {
        let active = store.config.enabled || buttons.isLearning
        switch type {
        case .otherMouseDown, .otherMouseUp:
            let n = Int(event.getIntegerValueField(.mouseEventButtonNumber))
            if diagnosticsOn {
                log(L("macOS  clique de mouse", "macOS  mouse click") + " \(type == .otherMouseDown ? "↓" : "↑")  " + L("botão", "button") + " \(n + 1)  → \(Trigger.button(n).title)")
            }
            if type == .otherMouseDown && !active { return event }
            let swallow = type == .otherMouseDown
                ? buttons.press(.button(n), location: event.location)
                : buttons.release(.button(n))
            if type == .otherMouseUp && !buttonTapWanted { buttonTap.setEnabled(false) }
            return swallow ? nil : event
        case .otherMouseDragged:
            let n = Int(event.getIntegerValueField(.mouseEventButtonNumber))
            let dx = event.getDoubleValueField(.mouseEventDeltaX)
            let dy = event.getDoubleValueField(.mouseEventDeltaY)
            if buttons.tracking { buttons.move(dx: dx, dy: dy) }
            return buttons.dragged(.button(n), dx: dx, dy: dy) ? nil : event
        default:
            return event
        }
    }

    private func handleKeyTap(_ type: CGEventType, _ event: CGEvent) -> CGEvent? {
        let suppress = (hidReady && hid.shouldSuppress(type, event))
            || (keyboardHIDReady && keyboardHID.shouldSuppress(type, event))
        if diagnosticsOn, let text = Self.describe(type, event) {
            log("macOS  \(text)\(suppress ? L("  (sinal HID mapeado: bloqueado)", "  (mapped HID signal: blocked)") : "")")
        }
        if suppress { return nil }
        if pageZoom.handleKey(type, event) { return nil }
        let hadCapturedKeys = keyboard.hasCapturedKeys
        let consumed = keyboard.handle(type, event)
        if hadCapturedKeys != keyboard.hasCapturedKeys {
            DispatchQueue.main.async { [weak self] in self?.updateKeyTap() }
        }
        return consumed ? nil : event
    }

    private static func describe(_ type: CGEventType, _ event: CGEvent) -> String? {
        switch type.rawValue {
        case 14:
            guard let media = HIDMonitor.mediaKey(event) else { return nil }
            return L("tecla de mídia", "media key") + " \(media.pressed ? "↓" : "↑")  " + L("código", "code") + " \(media.code)"
        case 31:
            return L("gesto de swipe (alguns mouses mandam Voltar/Avançar assim)", "swipe gesture (some mice send Back/Forward this way)")
        default:
            return nil
        }
    }

    private func log(_ text: String) {
        guard diagnosticsOn else { return }
        if diagnosticLines.count == 80 { diagnosticLines.removeFirst() }
        diagnosticLines.append(text)
        guard diagnosticFlush == nil else { return }
        let flush = DispatchWorkItem { [weak self] in
            guard let self else { return }
            self.channel.send(.log, ["lines": self.diagnosticLines])
            self.diagnosticLines.removeAll(keepingCapacity: true)
            self.diagnosticFlush = nil
        }
        diagnosticFlush = flush
        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(50), execute: flush)
    }

    /// Memória física usada pelo Helper, em MB (o mesmo número que o Monitor de Atividade mostra).
    static func memoryFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : 0
    }
}
