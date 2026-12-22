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

    func update(_ newSettings: ScrollSettings) {
        guard settings != newSettings else { return }
        reset()
        settings = newSettings
    }

    func reset() {
        timer?.cancel()
        timer = nil
        physics.reset()
    }

    func handle(_ event: CGEvent) -> CGEvent? {
        // Trackpad e Magic Mouse já mandam rolagem contínua e suave.
        if event.getIntegerValueField(.scrollWheelEventIsContinuous) != 0 { return event }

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
            // Lê os três antes de gravar: mudar o campo de linhas faz o macOS recalcular os outros
            // dois, e o fator era aplicado duas vezes (invertido duas vezes, voltava ao original).
            let l = Double(e.getIntegerValueField(line))
            let p = Double(e.getIntegerValueField(point))
            let f = e.getDoubleValueField(fixed)
            if l != 0 { e.setIntegerValueField(line, value: Int64((l * factor).rounded(.awayFromZero))) }
            e.setDoubleValueField(fixed, value: f * factor)
            e.setIntegerValueField(point, value: Int64((p * factor).rounded()))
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
