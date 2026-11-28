import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// Keycodes que digitam um caractere no layout de teclado atual.
///
/// Atalhos de menu (⌘W, ⌘T, ⌃⌘Q...) são reconhecidos pelo caractere, não pela posição da tecla.
/// Mandar sempre a posição do QWERTY americano faz "Fechar aba" virar ⌘Z (Desfazer) num AZERTY.
/// A consulta só acontece quando uma ação roda, sem cache nem observadores.
enum KeyboardLayout {
    /// Primeiro keycode (sem modificadores) que digita algum dos `characters`; senão, `fallback`.
    static func keyCode(typing characters: [String], fallback: CGKeyCode) -> CGKeyCode {
        guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return fallback }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue()
        guard let bytes = CFDataGetBytePtr(data) else { return fallback }
        let layout = UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self)
        let keyboardType = UInt32(LMGetKbdType())

        var typed: [String: CGKeyCode] = [:]
        for code in 0 ..< 128 {
            var deadKeys: UInt32 = 0
            var length = 0
            var chars = [UniChar](repeating: 0, count: 4)
            let status = UCKeyTranslate(layout, UInt16(code), UInt16(kUCKeyActionDown), 0, keyboardType,
                                        OptionBits(1 << kUCKeyTranslateNoDeadKeysBit),
                                        &deadKeys, chars.count, &length, &chars)
            guard status == 0, length > 0 else { continue }
            let text = String(utf16CodeUnits: chars, count: length).lowercased()
            if typed[text] == nil { typed[text] = CGKeyCode(code) }
        }
        for character in characters {
            if let code = typed[character.lowercased()] { return code }
        }
        return fallback
    }
}
