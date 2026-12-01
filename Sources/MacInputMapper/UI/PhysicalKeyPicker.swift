import MacInputMapperShared
import SwiftUI

struct PhysicalKeyPicker: View {
    let mapped: [Trigger]
    let select: (Trigger) -> Void
    let cancel: () -> Void

    // Códigos físicos do macOS, ordenados como num teclado ANSI.
    private let rows: [[UInt16]] = [
        [53, 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111],
        [50, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24, 51],
        [48, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42],
        [0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39, 36],
        [6, 7, 8, 9, 11, 45, 46, 43, 47, 44],
        [49, 123, 126, 125, 124, 115, 119, 116, 121, 117, 105, 107, 113]
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(L("Escolher tecla física", "Choose physical key")).font(.title2.weight(.semibold))
                Spacer()
                Button(L("Cancelar", "Cancel"), action: cancel).keyboardShortcut(.cancelAction)
            }
            Text(L("As posições seguem o layout ANSI. Para ABNT2 ou combinações, use Gravar tecla.",
                   "Positions follow the ANSI layout. For ABNT2 or key combinations, use Record key."))
                .font(.callout).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: 5) {
                        ForEach(rows[index], id: \.self) { code in
                            let trigger = Trigger.key(code: code, modifiers: 0)
                            let exists = mapped.contains(trigger)
                            Button {
                                select(trigger)
                            } label: {
                                Text(trigger.title)
                                    .font(.system(size: 12, weight: exists ? .semibold : .regular, design: .monospaced))
                                    .foregroundStyle(exists ? pulsoAccent : Color.primary)
                                    .frame(minWidth: 29, minHeight: 30)
                                    .padding(.horizontal, code == 49 ? 12 : 2)
                                    .background(exists ? pulsoAccent.opacity(0.13) : Color(nsColor: .controlBackgroundColor),
                                                in: RoundedRectangle(cornerRadius: 4))
                                    .overlay(RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.1)))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(20)
        .frame(minWidth: 600)
        .tint(pulsoAccent)
    }
}
