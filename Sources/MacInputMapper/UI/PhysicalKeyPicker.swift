import MacInputMapperShared
import SwiftUI

struct PhysicalKeyboard: View {
    let mapped: [Trigger]
    var showFunctionKeys = true
    let select: (Trigger) -> Void

    // Physical macOS key codes in ANSI order. Recording supports other layouts.
    private let rows: [[UInt16]] = [
        [53, 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111],
        [50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24, 51],
        [48, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42],
        [0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39, 36],
        [6, 7, 8, 9, 11, 45, 46, 43, 47, 44],
        [49, 123, 126, 125, 124, 115, 119, 116, 121, 117, 105, 107, 113]
    ]

    var body: some View {
            VStack(alignment: .leading, spacing: 7) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: 5) {
                        ForEach(index == 0 && !showFunctionKeys ? [UInt16(53)] : rows[index], id: \.self) { code in
                            let trigger = Trigger.key(code: code, modifiers: 0)
                            let exists = mapped.contains(trigger)
                            Button {
                                select(trigger)
                            } label: {
                                Text(keycap(code, title: trigger.title))
                                    .font(.system(size: 12, weight: exists ? .semibold : .medium, design: .monospaced))
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                    .foregroundStyle(exists ? pulsoAccent : Color.primary)
                                    .frame(maxWidth: .infinity, minHeight: 31)
                                    .background(exists ? pulsoSelection : Color(nsColor: .controlBackgroundColor),
                                                in: RoundedRectangle(cornerRadius: 5))
                                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(exists ? pulsoAccent.opacity(0.5) : pulsoLine))
                            }
                            .buttonStyle(.plain)
                            .help(exists ? L("Editar \(trigger.title)", "Edit \(trigger.title)") : L("Mapear \(trigger.title)", "Map \(trigger.title)"))
                            .accessibilityLabel(exists ? L("Editar mapeamento de \(trigger.title)", "Edit mapping for \(trigger.title)") : L("Mapear \(trigger.title)", "Map \(trigger.title)"))
                        }
                    }
                    .frame(maxWidth: index == 0 && !showFunctionKeys ? 60 : .infinity, alignment: .leading)
                }
            }
    }

    private func keycap(_ code: UInt16, title: String) -> String {
        switch code {
        case 49: return "␣"
        case 115: return "↖"
        case 119: return "↘"
        case 116: return "⇞"
        case 121: return "⇟"
        default: return title
        }
    }
}

struct SpecialKeysRow: View {
    let record: (SpecialKey) -> Void

    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
            ForEach(SpecialKey.allCases) { key in
                Button { record(key) } label: {
                    VStack(spacing: 6) {
                        Image(systemName: key.symbol).font(.system(size: 18))
                        Text(key.title).font(.caption).lineLimit(2)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(Color.primary)
                    .frame(maxWidth: .infinity, minHeight: 62)
                    .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(pulsoLine))
                }
                .buttonStyle(.plain)
                .help(L("Gravar \(key.title)", "Record \(key.title)"))
                .accessibilityLabel(L("Gravar tecla \(key.title)", "Record \(key.title) key"))
            }
        }
    }
}
