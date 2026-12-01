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
        return String(format: "%.2g×", PointerSettings.multiplier(forSpeed: s))
    }

    var body: some View {
        PageHeader(title: L("Ponteiro", "Pointer"),
                   subtitle: L("Ajuste a velocidade e a aceleração do mouse.", "Adjust mouse speed and acceleration."))
        if !store.config.enabled {
            HStack {
                Label(L("App pausado. Os ajustes do ponteiro estão suspensos.", "App paused. Pointer adjustments are suspended."),
                      systemImage: "pause.circle")
                    .foregroundStyle(.secondary)
                Spacer()
                Button(L("Ativar", "Enable")) { store.config.enabled = true }
            }
            .font(.callout)
        }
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
                    Button(L("Reaplicar ajustes", "Reapply settings")) {
                        store.flush()
                        core.reapplyPointer()
                    }
                    .disabled(!store.config.enabled)
                    Spacer()
                    Button(L("Voltar ao meio", "Reset to middle")) { store.config.pointer.speed = 0.5 }
                        .buttonStyle(.link)
                }
                Divider()
                PointerDPISettings()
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

private struct PointerDPISettings: View {
    @EnvironmentObject private var store: ConfigStore
    @ViewState private var reference = ""
    @ViewState private var target = ""
    @ViewState private var error: String?
    private let presets = [400, 800, 1200, 1600, 2400, 3200, 6400]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            SettingRow(title: L("DPI do mouse", "Mouse DPI"),
                       detail: L("Informe o DPI escolhido no botão ou no software do mouse.", "Enter the DPI selected using your mouse button or its software."),
                       symbol: "computermouse") {
                TextField(L("Ex. 1600", "e.g. 1600"), text: $reference)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 85)
                    .accessibilityLabel(Text(L("DPI de referência do mouse", "Mouse reference DPI")))
                    .help(L("Deixe vazio e clique em Definir para remover a referência.", "Leave empty and click Set to remove the reference."))
                    .onSubmit(saveReference)
                Button(L("Definir", "Set"), action: saveReference)
            }
            if store.config.pointer.acceleration {
                Text(L("Desative a aceleração para escolher a sensibilidade em DPI equivalente.",
                       "Turn off acceleration to choose sensitivity in equivalent DPI."))
                    .font(.caption).foregroundStyle(.secondary)
            } else if let referenceDPI = store.config.pointer.referenceDPI {
                SettingRow(title: L("DPI equivalente", "Equivalent DPI"),
                           detail: L("Sensibilidade por software de \(max(1, Int(ceil(Double(referenceDPI) / 4)))) a \(referenceDPI * 4).",
                                     "Software sensitivity from \(max(1, Int(ceil(Double(referenceDPI) / 4)))) to \(referenceDPI * 4)."),
                           symbol: "scope") {
                    Menu(L("Predefinições", "Presets")) {
                        ForEach(presets, id: \.self) { dpi in
                            Button("\(dpi)") { apply(dpi) }
                                .disabled(Double(dpi) < Double(referenceDPI) / 4 || dpi > referenceDPI * 4)
                        }
                    }
                    .fixedSize()
                    TextField(L("DPI equivalente", "Equivalent DPI"), text: $target)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 85)
                        .accessibilityLabel(Text(L("DPI equivalente desejado", "Desired equivalent DPI")))
                        .onSubmit(saveTarget)
                    Button(L("Aplicar", "Apply"), action: saveTarget)
                }
                Text(L("O ajuste multiplica a velocidade no macOS. Mantenha o DPI físico informado como referência.",
                       "This scales pointer speed in macOS. Keep your mouse at the reference hardware DPI."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.caption).foregroundStyle(.red)
            }
        }
        .onAppear {
            reference = store.config.pointer.referenceDPI.map(String.init) ?? ""
            refreshTarget()
        }
        .onChange(of: store.config.pointer.referenceDPI) { dpi in
            reference = dpi.map(String.init) ?? ""
            refreshTarget()
        }
        .onChange(of: store.config.pointer.speed) { _ in refreshTarget() }
        .onChange(of: store.config.pointer.acceleration) { _ in refreshTarget() }
    }

    private func saveReference() {
        let value = reference.trimmingCharacters(in: .whitespaces)
        if value.isEmpty {
            store.config.pointer.referenceDPI = nil
            refreshTarget()
            error = nil
            return
        }
        guard let dpi = Int(value),
              PointerSettings.referenceDPIRange.contains(dpi) else {
            error = L("Informe um DPI entre 50 e 50000.", "Enter a DPI between 50 and 50000.")
            return
        }
        store.config.pointer.referenceDPI = dpi
        reference = String(dpi)
        refreshTarget()
        error = nil
    }

    private func saveTarget() {
        guard let dpi = Int(target.trimmingCharacters(in: .whitespaces)) else {
            error = L("Informe um valor inteiro de DPI.", "Enter a whole DPI value.")
            return
        }
        apply(dpi)
    }

    private func apply(_ dpi: Int) {
        var settings = store.config.pointer
        guard settings.setEquivalentDPI(dpi) else {
            error = L("Escolha um DPI dentro do intervalo exibido.", "Choose a DPI within the displayed range.")
            return
        }
        store.config.pointer = settings
        refreshTarget()
        error = nil
    }

    private func refreshTarget() {
        target = store.config.pointer.equivalentDPI.map(String.init) ?? ""
    }
}
