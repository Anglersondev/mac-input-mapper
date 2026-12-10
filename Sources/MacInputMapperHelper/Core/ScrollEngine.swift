import MacInputMapperShared
import CoreGraphics
import Foundation

/// Rolagem suave, direção e velocidade, só para rodinhas de mouse (trackpad e Magic Mouse passam intactos).
/// O timer de animação só existe enquanto há rolagem acontecendo: parado, o custo é zero.
final class ScrollEngine {
    private var settings = ScrollSettings()
    private var flags: CGEventFlags = []
    private var physics = ScrollPhysics()
    private var timer: DispatchSourceTimer?
    private static let modifierMask: CGEventFlags = [.maskShift, .maskControl, .maskAlternate, .maskCommand, .maskSecondaryFn]

    // Zoom da página: modificador + rodinha manda ⌘+ / ⌘-; recarregar a página manda ⌘0.
    private var zoom = ScrollZoom()
    private let scheduler: Scheduler
    private let frontApp: () -> String?
    private let sendZoom: (ActionRunner.ZoomCommand) -> Void
    private let keyCode: ([String], CGKeyCode) -> CGKeyCode
    private var zoomReset: ScheduledWork?
    /// Há zoom aplicado que o app ainda vai desfazer ao recarregar. Liga o tap de teclado só enquanto isso.
    private(set) var zoomActive = false {
        didSet { if zoomActive != oldValue { onZoomActiveChange?() } }
    }
    var onZoomActiveChange: (() -> Void)?

    init(scheduler: Scheduler = MainQueueScheduler(),
         frontApp: @escaping () -> String? = { FrontApp.bundleID },
         sendZoom: @escaping (ActionRunner.ZoomCommand) -> Void = ActionRunner.zoom,
         keyCode: @escaping ([String], CGKeyCode) -> CGKeyCode = { KeyboardLayout.keyCode(typing: $0, fallback: $1) }) {
        self.scheduler = scheduler
        self.frontApp = frontApp
        self.sendZoom = sendZoom
        self.keyCode = keyCode
    }

    func update(_ newSettings: ScrollSettings) {
        guard settings != newSettings else { return }
        reset()
        settings = newSettings
        if !newSettings.zoom || !newSettings.zoomResetOnReload { zoomReset?.cancel(); zoomActive = false }
    }

    func reset() {
        timer?.cancel()
        timer = nil
        physics.reset()
        zoom.reset()
    }

    // MARK: Zoom

    private var inZoomBrowser: Bool { frontApp().map(ScrollZoom.browsers.contains) ?? false }

    private func zoomApplies(_ event: CGEvent) -> Bool {
        settings.zoom
            && event.flags.intersection(Self.modifierMask) == ScrollZoom.flag(for: settings.zoomModifier)
            && inZoomBrowser
    }

    /// Soma os passos do giro e manda os atalhos. Rolagem horizontal não é zoom e passa intacta.
    private func handleZoom(_ event: CGEvent) -> CGEvent? {
        let lines = Self.lines(event, .scrollWheelEventDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis1)
        if lines == 0 { return event }
        let steps = zoom.steps(forLines: lines, inverted: settings.zoomInverted)
        for _ in 0 ..< abs(steps) { sendZoom(steps > 0 ? .zoomIn : .zoomOut) }
        if steps != 0 { zoomReset?.cancel(); zoomActive = true }
        return nil
    }

    /// Tecla apertada no navegador: ⌘R (recarregar) desfaz o zoom depois que a página recarrega;
    /// ⌘0 feito à mão só zera o estado, sem mandar de novo.
    func noteKey(code: CGKeyCode, flags: CGEventFlags) {
        guard zoomActive, inZoomBrowser, flags.contains(.maskCommand) else { return }
        if code == keyCode(["0"], 29) {
            zoomActive = false
        } else if settings.zoomResetOnReload, code == keyCode(["r"], 15) {
            zoomActive = false
            zoomReset?.cancel()
            zoomReset = scheduler.schedule(after: 0.25) { [weak self] in self?.sendZoom(.reset) }
        }
    }

    func handle(_ event: CGEvent) -> CGEvent? {
        // Trackpad e Magic Mouse já mandam rolagem contínua e suave.
        if event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0 { return event }
        if zoomApplies(event) { return handleZoom(event) }

        guard settings.smooth else {
            let sign = settings.reverse ? -1.0 : 1.0
            if sign == 1 && settings.speed == 1 { return event }
            scale(event, by: sign * settings.speed)
            return event
        }

        let lineY = Self.lines(event, .scrollWheelEventDeltaAxis1, .scrollWheelEventFixedPtDeltaAxis1)
        let lineX = Self.lines(event, .scrollWheelEventDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2)
        if lineY == 0 && lineX == 0 { return event }
        // Modificador trocado no meio (⇧ para rolar de lado, ⌘ para zoom): começa do zero.
        // Só os modificadores contam; outros bits das flags variam entre eventos da mesma rodinha.
        let mods = event.flags.intersection(Self.modifierMask)
        if mods != flags.intersection(Self.modifierMask) { reset() }
        flags = event.flags
        physics.add(lineY: lineY, lineX: lineX, speed: settings.speed, reverse: settings.reverse,
                    now: ProcessInfo.processInfo.systemUptime)
        startTimer()
        return nil
    }

    /// Linhas do evento. Rodinhas de alta resolução mandam frações de linha com o campo inteiro em 0;
    /// antes esses eventos passavam direto, sem suavização nem inversão (a direção "tremia").
    private static func lines(_ e: CGEvent, _ line: CGEventField, _ fixed: CGEventField) -> Double {
        let whole = e.getIntegerValueField(line)
        return whole != 0 ? Double(whole) : e.getDoubleValueField(fixed)
    }

    private func scale(_ e: CGEvent, by factor: Double) {
        for (line, point, fixed) in [
            (CGEventField.scrollWheelEventDeltaAxis1, CGEventField.scrollWheelEventPointDeltaAxis1, CGEventField.scrollWheelEventFixedPtDeltaAxis1),
            (.scrollWheelEventDeltaAxis2, .scrollWheelEventPointDeltaAxis2, .scrollWheelEventFixedPtDeltaAxis2),
        ] {
            let l = Double(e.getIntegerValueField(line))
            if l != 0 {
                let scaled = l * factor
                e.setIntegerValueField(line, value: Int64(scaled.rounded(.awayFromZero)))
            }
            e.setIntegerValueField(point, value: Int64((Double(e.getIntegerValueField(point)) * factor).rounded()))
            e.setDoubleValueField(fixed, value: e.getDoubleValueField(fixed) * factor)
        }
    }

    private func startTimer() {
        guard timer == nil else { return }
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now(), repeating: .milliseconds(8), leeway: .milliseconds(1))
        t.setEventHandler { [weak self] in self?.frame() }
        timer = t
        t.resume()
    }

    private func frame() {
        let step = physics.nextFrame()
        if step.dy != 0 || step.dx != 0,
           let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 2, wheel1: step.dy, wheel2: step.dx, wheel3: 0) {
            e.flags = flags
            e.setIntegerValueField(.eventSourceUserData, value: ActionRunner.marker)
            e.post(tap: .cghidEventTap)
        }
        if step.finished {
            timer?.cancel()
            timer = nil
        }
    }
}
