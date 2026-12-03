import Foundation
import MacInputMapperShared

/// Correlaciona o tipo, código, fase e horário dos eventos Quartz com o relatório recebido do mouse.
///
/// Um evento de teclado só é bloqueado quando o mouse mandou o mesmo sinal, para um gatilho
/// configurado, até 12 ms antes ou depois. Um teclado comum nunca entra aqui: as teclas dele
/// passam intactas mesmo com o mouse em uso.
struct HIDCorrelation {
    enum Signal: Hashable {
        case key(Int64)
        case media(Int)
        case swipe
    }

    private struct Match {
        let signal: Signal
        let pressed: Bool
        let time: UInt64
    }

    static let tolerance: UInt64 = 12_000_000 // 12 ms, em nanossegundos
    private static let capacity = 32
    private var pending: [Match] = []
    /// Sinais de gatilhos configurados que o mouse está segurando agora (contagem por aperto).
    /// Servem para engolir as repetições automáticas de tecla, que não têm relatório HID próprio.
    private var held: [Signal: Int] = [:]

    /// Sinal Quartz que o macOS gera para um gatilho HID, ou nil se não houver um conhecido.
    static func signal(for trigger: Trigger, pressed: Bool) -> Signal? {
        switch trigger {
        case .hid(Trigger.keyboardPage, let usage):
            guard let code = KeyNames.keyCode(forUsage: usage) else { return nil }
            return .key(Int64(code))
        case .hid(Trigger.consumerPage, 0x224), .hid(Trigger.consumerPage, 0x225),
             .keyboardHID(Trigger.consumerPage, 0x224), .keyboardHID(Trigger.consumerPage, 0x225):
            // Voltar/Avançar viram um gesto de swipe, que não tem soltura.
            return pressed ? .swipe : nil
        case .hid(Trigger.consumerPage, let usage), .keyboardHID(Trigger.consumerPage, let usage):
            guard let code = KeyNames.mediaKeyType(forConsumerUsage: usage) else { return nil }
            return .media(code)
        default:
            return nil
        }
    }

    mutating func record(_ trigger: Trigger, pressed: Bool, time: UInt64) {
        guard let signal = Self.signal(for: trigger, pressed: pressed) else { return }
        if signal != .swipe {
            if pressed {
                held[signal, default: 0] += 1
            } else {
                release(signal)
            }
        }
        pending.removeAll { time > $0.time && time - $0.time > Self.tolerance }
        if pending.count == Self.capacity { pending.removeFirst() }
        pending.append(Match(signal: signal, pressed: pressed, time: time))
    }

    /// O dispositivo sumiu com o gatilho apertado.
    mutating func forget(_ trigger: Trigger) {
        guard let signal = Self.signal(for: trigger, pressed: false) else { return }
        release(signal)
    }

    private mutating func release(_ signal: Signal) {
        guard let count = held[signal] else { return }
        held[signal] = count > 1 ? count - 1 : nil
    }

    /// true se o evento Quartz corresponde a um sinal do mouse e deve ser bloqueado.
    /// Cada relatório HID bloqueia no máximo um evento. Repetições automáticas (tecla segurada)
    /// são bloqueadas enquanto o mouse continuar segurando o mesmo sinal.
    mutating func consume(_ signal: Signal, pressed: Bool, isRepeat: Bool = false, time: UInt64) -> Bool {
        if let i = pending.firstIndex(where: {
            let delta = max(time, $0.time) - min(time, $0.time)
            return $0.signal == signal && $0.pressed == pressed && delta <= Self.tolerance
        }) {
            pending.remove(at: i)
            return true
        }
        return isRepeat && pressed && held[signal] != nil
    }
}

/// Relógio comum entre relatórios HID e eventos Quartz, em nanossegundos desde o boot.
enum HostTime {
    static let timebase: (numer: UInt64, denom: UInt64) = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return (numer: UInt64(max(info.numer, 1)), denom: UInt64(max(info.denom, 1)))
    }()

    /// Ticks de mach_absolute_time (o relógio dos relatórios HID) em nanossegundos, sem perder precisão.
    static func nanoseconds(fromTicks ticks: UInt64, numer: UInt64 = timebase.numer, denom: UInt64 = timebase.denom) -> UInt64 {
        if numer == denom { return ticks }
        let product = ticks.multipliedFullWidth(by: numer)
        guard product.high < denom else { return .max }
        return denom.dividingFullWidth(product).quotient
    }

    /// Horário de um CGEvent em nanossegundos.
    ///
    /// A documentação diz que o timestamp do CGEvent está em nanossegundos, mas há Macs que o
    /// entregam em ticks de mach_absolute_time (nos Macs Intel as duas unidades coincidem).
    /// Comparamos com o "agora" nas duas unidades e ficamos com a que faz sentido, para que a
    /// janela de 12 ms funcione igual em Apple Silicon e Intel. Sem timestamp, vale o agora.
    static func eventNanoseconds(_ raw: UInt64, nowTicks: UInt64,
                                 numer: UInt64 = timebase.numer, denom: UInt64 = timebase.denom) -> UInt64 {
        let nowNanos = nanoseconds(fromTicks: nowTicks, numer: numer, denom: denom)
        guard raw != 0 else { return nowNanos }
        if numer == denom { return raw }
        return distance(raw, nowNanos) <= distance(raw, nowTicks)
            ? raw
            : nanoseconds(fromTicks: raw, numer: numer, denom: denom)
    }

    private static func distance(_ a: UInt64, _ b: UInt64) -> UInt64 { a > b ? a - b : b - a }
}
