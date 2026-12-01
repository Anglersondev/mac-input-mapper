import Foundation
import MacInputMapperShared

/// As contas do ponteiro, separadas do driver para serem testadas.
///
/// Valores do driver HID em ponto fixo 16.16: aceleração 1.0 = 65536, resolução 400 dpi = 400 × 65536.
enum PointerMath {
    /// Resolução padrão do IOHIDFamily: 400 dpi.
    static let defaultResolution = 400 * 65536
    /// Limites aceitos pelo driver (5 a 1995 dpi).
    static let resolutionRange = (5 * 65536) ... (1995 * 65536)
    /// Aceleração padrão do macOS quando o usuário nunca mexeu no ajuste.
    static let defaultSystemAcceleration = 0.6875

    /// 0.25× a 4×, com 1× no meio (velocidade 0.5).
    static func multiplier(forSpeed speed: Double) -> Double {
        PointerSettings.multiplier(forSpeed: speed)
    }

    /// Sem aceleração, a velocidade vem da resolução: resolução menor = ponteiro mais rápido.
    static func linearResolution(forSpeed speed: Double) -> Int {
        let value = Int((Double(defaultResolution) / multiplier(forSpeed: speed)).rounded())
        return min(resolutionRange.upperBound, max(resolutionRange.lowerBound, value))
    }

    /// Com aceleração, a velocidade é a "velocidade de rastreamento" do macOS (0 a 3).
    static func trackingAcceleration(forSpeed speed: Double) -> Double {
        min(1, max(0, speed)) * 3
    }

    static func fixed(_ value: Double) -> Int {
        Int((value * 65536).rounded())
    }

    /// Lê `com.apple.mouse.scaling` como os Ajustes do Sistema gravam (número) ou como
    /// `defaults write` sem tipo grava (texto). Qualquer outra coisa vira o padrão do macOS.
    static func systemAcceleration(from value: Any?) -> Double {
        if let number = value as? NSNumber, number.doubleValue.isFinite { return number.doubleValue }
        if let text = value as? String, let number = Double(text.trimmingCharacters(in: .whitespaces)), number.isFinite {
            return number
        }
        return defaultSystemAcceleration
    }
}
