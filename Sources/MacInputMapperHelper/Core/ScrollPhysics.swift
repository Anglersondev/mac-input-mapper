import Foundation

/// A matemática da rolagem suave, separada dos eventos para poder ser testada.
///
/// Cada "clique" da rodinha vira uma distância em pixels; a cada quadro sai uma fração do que
/// falta (curva de desaceleração); os últimos 2 px saem de uma vez. Girar rápido acelera.
struct ScrollPhysics {
    /// Pixels por "clique" da rodinha na velocidade 1.
    var pixelsPerLine = 40.0
    /// Fração do restante aplicada por quadro.
    var easing = 0.22
    /// Intervalo entre cliques que conta como giro rápido.
    var streakWindow: TimeInterval = 0.08

    private(set) var remainingY = 0.0
    private(set) var remainingX = 0.0
    private var carryY = 0.0
    private var carryX = 0.0
    private var lastTick: TimeInterval?
    private(set) var streak = 1.0

    var isIdle: Bool { remainingY == 0 && remainingX == 0 }

    mutating func reset() {
        remainingY = 0
        remainingX = 0
        carryY = 0
        carryX = 0
        lastTick = nil
        streak = 1
    }

    /// Soma um giro da rodinha, em linhas (podem ser frações em rodinhas de alta resolução).
    mutating func add(lineY: Double, lineX: Double, speed: Double, reverse: Bool, now: TimeInterval) {
        let sign = reverse ? -1.0 : 1.0
        // Rodinhas de alta resolução mandam vários pedaços por clique: cada pedaço acelera só na
        // proporção dele, senão um giro lento já chegaria a 5×.
        let amount = min(1, abs(lineY) + abs(lineX))
        if let last = lastTick, now - last >= 0, now - last < streakWindow {
            streak = min(streak + 0.4 * amount, 5)
        } else {
            streak = 1
        }
        lastTick = now

        // Mudou de direção: descarta o que sobrou na direção antiga.
        if lineY != 0 && (remainingY * lineY * sign) < 0 {
            remainingY = 0
            carryY = 0
        }
        if lineX != 0 && (remainingX * lineX * sign) < 0 {
            remainingX = 0
            carryX = 0
        }

        let step = pixelsPerLine * speed * streak * sign
        remainingY += lineY * step
        remainingX += lineX * step
    }

    /// Pixels inteiros a enviar neste quadro. `finished` indica que a animação acabou.
    mutating func nextFrame() -> (dy: Int32, dx: Int32, finished: Bool) {
        let dy = Self.take(&remainingY, &carryY, easing)
        let dx = Self.take(&remainingX, &carryX, easing)
        return (dy, dx, isIdle)
    }

    private static func take(_ remaining: inout Double, _ carry: inout Double, _ easing: Double) -> Int32 {
        guard abs(remaining) >= 2 else {
            // Último pedaço: arredonda o que sobrou das frações. Antes elas eram descartadas e
            // três cliques rendiam 119 px em vez de 120.
            let last = (carry + remaining).rounded()
            remaining = 0
            carry = 0
            return pixels(last)
        }
        let d = remaining * easing
        remaining -= d
        carry += d
        let whole = carry.rounded(.towardZero)
        carry -= whole
        return pixels(whole)
    }

    /// Converte sem estourar, mesmo com valores absurdos vindos de um dispositivo com defeito.
    private static func pixels(_ value: Double) -> Int32 {
        guard value.isFinite else { return 0 }
        return Int32(max(Double(Int32.min), min(Double(Int32.max), value)))
    }
}
