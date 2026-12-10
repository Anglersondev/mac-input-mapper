import CoreGraphics
import Foundation
import MacInputMapperShared

/// Converte a rodinha em passos de zoom. Frações de linha (rodinhas de alta resolução) se acumulam
/// até completar um passo, e nenhuma fração se perde.
struct ScrollZoom {
    /// Navegadores que seguem ⌘+, ⌘- e ⌘0. O Chrome e o Firefox já dão zoom com ⌃ + rodinha por conta própria.
    static let browsers: Set<String> = ["com.apple.Safari", "com.apple.SafariTechnologyPreview"]
    /// Um giro rápido não pode mandar dezenas de atalhos de uma vez.
    static let maxStepsPerEvent = 3

    private var remainder = 0.0

    /// Passos de zoom para essas linhas de rodinha: positivo aumenta, negativo diminui.
    mutating func steps(forLines lines: Double, inverted: Bool) -> Int {
        remainder += inverted ? -lines : lines
        let whole = Int(remainder.rounded(.towardZero))
        remainder -= Double(whole)
        return max(-Self.maxStepsPerEvent, min(Self.maxStepsPerEvent, whole))
    }

    mutating func reset() { remainder = 0 }

    static func flag(for modifier: ZoomModifier) -> CGEventFlags {
        modifier == .control ? .maskControl : .maskAlternate
    }
}
