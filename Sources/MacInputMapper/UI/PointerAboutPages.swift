import AppKit
import MacInputMapperShared
import SwiftUI

struct PointerPage: View {
    @EnvironmentObject var core: HelperLink
    @EnvironmentObject var store: ConfigStore

    private var speedLabel: String {
        let s = store.config.pointer.speed
        if store.config.pointer.acceleration {
            return String(format: "%.0f%%", s * 100)
        }
        return String(format: "%.2g×", pow(4, s * 2 - 1))
    }

    var body: some View {
        PageHeader(title: L("Ponteiro", "Pointer"),
                   subtitle: L("Ajuste a velocidade e a aceleração do mouse.", "Adjust mouse speed and acceleration."))
        Card {
            SettingRow(title: L("Ajustar o ponteiro pelo Mac Input Mapper", "Adjust the pointer with Mac Input Mapper"),
                       detail: L("Desligado, valem os ajustes do macOS.", "When off, macOS settings apply."),
                       symbol: "slider.horizontal.3") {
                Toggle(L("Ajustar o ponteiro pelo Mac Input Mapper", "Adjust the pointer with Mac Input Mapper"), isOn: $store.config.pointer.custom).toggleStyle(.switch).labelsHidden()
            }
            if store.config.pointer.custom {
                Divider()
                SettingRow(title: L("Aceleração do mouse", "Mouse acceleration"),
                           detail: store.config.pointer.acceleration
                               ? L("Mexer rápido leva o ponteiro mais longe (padrão do macOS).", "Moving fast takes the pointer further (macOS default).")
                               : L("Desligada: o ponteiro anda sempre a mesma distância para o mesmo movimento, como em jogos e design.", "Off: the pointer always moves the same distance for the same motion, as in games and design."),
                           symbol: "gauge.with.dots.needle.67percent") {
                    Toggle(L("Aceleração do mouse", "Mouse acceleration"), isOn: $store.config.pointer.acceleration).toggleStyle(.switch).labelsHidden()
                }
                Divider()
                SettingRow(title: L("Velocidade", "Speed"), detail: speedLabel, symbol: "speedometer") {
                    HStack {
                        Image(systemName: "tortoise").foregroundStyle(.secondary).accessibilityHidden(true)
                        Slider(value: $store.config.pointer.speed, in: 0 ... 1)
                            .frame(width: 200)
                            .accessibilityLabel(Text(L("Velocidade do ponteiro", "Pointer speed")))
                            .accessibilityValue(Text(speedLabel))
                        Image(systemName: "hare").foregroundStyle(.secondary).accessibilityHidden(true)
                    }
                }
                HStack {
                    Spacer()
                    Button(L("Voltar ao meio", "Reset to middle")) { store.config.pointer.speed = 0.5 }
                        .buttonStyle(.link)
                }
                if !core.status.pointerReport.isEmpty {
                    Label(core.status.pointerReport, systemImage: "info.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
            }
        }
        LoginItemSetting()
    }
}
