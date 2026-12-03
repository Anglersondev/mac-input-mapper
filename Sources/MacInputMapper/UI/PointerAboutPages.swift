import AppKit
import MacInputMapperShared
import SwiftUI

struct PointerPage: View {
    @EnvironmentObject private var core: HelperLink
    @EnvironmentObject private var store: ConfigStore
    @ViewState private var devices: [DetectedDevice] = []

    private var multiplier: Double {
        PointerSettings.multiplier(forSpeed: store.config.pointer.speed)
    }

    private var speedLabel: String {
        store.config.pointer.acceleration
            ? String(format: "%.0f%%", store.config.pointer.speed * 100)
            : String(format: "%.2g×", multiplier)
    }

    private var confirmed: Bool {
        guard store.config.enabled, store.config.pointer.custom,
              let applied = core.status.pointerAppliedMultiplier else { return false }
        return abs(applied - multiplier) < 0.0001
    }

    var body: some View {
        PageHeader(title: L("Ponteiro", "Pointer"),
                   subtitle: L("Escolha a sensibilidade e como o mouse responde ao movimento.", "Choose your sensitivity and how your mouse responds."))
        DeviceSummary(devices: devices, symbol: "computermouse")
            .onAppear { devices = DetectedDevice.read(usage: 2) }
        if !store.config.enabled {
            HStack(spacing: 12) {
                Label(L("Ative o app para aplicar os ajustes abaixo.", "Enable the app to apply the settings below."),
                      systemImage: "pause.circle")
                    .foregroundStyle(.secondary)
                Spacer()
                Button(L("Ativar", "Enable")) { store.config.enabled = true }
                    .buttonStyle(.borderedProminent)
            }
            .font(.callout)
        }
        Card {
            SettingRow(title: L("Personalizar o ponteiro", "Customize pointer"),
                       detail: L("Aplique sua velocidade e aceleração ao mouse.", "Apply your speed and acceleration settings to the mouse."),
                       symbol: "slider.horizontal.3") {
                Toggle(L("Personalizar o ponteiro", "Customize pointer"), isOn: $store.config.pointer.custom)
                    .toggleStyle(.switch).labelsHidden()
            }
            if store.config.pointer.custom {
                Divider()
                SettingRow(title: L("Aceleração", "Acceleration"),
                           detail: store.config.pointer.acceleration
                               ? L("Movimentos rápidos percorrem mais distância.", "Faster movement travels farther.")
                               : L("Sensibilidade constante para movimentos lentos e rápidos.", "Consistent sensitivity for slow and fast movement."),
                           symbol: "gauge.with.dots.needle.67percent") {
                    Toggle(L("Aceleração do mouse", "Mouse acceleration"), isOn: $store.config.pointer.acceleration)
                        .toggleStyle(.switch).labelsHidden()
                }
                Divider()
                HStack {
                    Text(L("Velocidade", "Speed")).fontWeight(.medium)
                    Spacer()
                    Text(speedLabel).monospacedDigit().foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    Image(systemName: "tortoise").foregroundStyle(.secondary).accessibilityHidden(true)
                    Slider(value: $store.config.pointer.speed, in: 0 ... 1)
                        .accessibilityLabel(Text(L("Velocidade do ponteiro", "Pointer speed")))
                        .accessibilityValue(Text(speedLabel))
                    Image(systemName: "hare").foregroundStyle(.secondary).accessibilityHidden(true)
                }
                if !store.config.pointer.acceleration {
                    HStack(spacing: 8) {
                        ForEach([0.0, 0.25, 0.5, 0.75, 1.0], id: \.self) { speed in
                            Button(String(format: "%.2g×", PointerSettings.multiplier(forSpeed: speed))) {
                                store.config.pointer.speed = speed
                            }
                            .buttonStyle(.bordered)
                            .tint(abs(speed - store.config.pointer.speed) < 0.001 ? pulsoAccent : Color.secondary)
                        }
                        Spacer()
                    }
                }
            }
        }
        if store.config.pointer.custom {
            PointerDPISettings()
            HStack(spacing: 9) {
                Image(systemName: confirmed ? "checkmark.circle.fill" : "info.circle")
                    .foregroundStyle(confirmed ? Color.green : Color.secondary)
                Text(confirmed
                     ? L("Aplicado ao mouse · \(speedLabel)", "Applied to mouse · \(speedLabel)")
                     : (!store.config.enabled ? L("Ajustes salvos. App pausado.", "Settings saved. App paused.")
                        : L("Confira a aplicação dos ajustes em Detalhes.", "Check settings application in Details.")))
                    .font(.callout)
                Spacer()
                Button(L("Reaplicar", "Reapply")) {
                    store.flush()
                    core.reapplyPointer()
                }
                .disabled(!store.config.enabled || !core.connected)
            }
            if !core.status.pointerReport.isEmpty {
                DisclosureGroup(L("Detalhes do driver", "Driver details")) {
                    Text(core.status.pointerReport)
                        .font(.caption).foregroundStyle(.secondary).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .font(.callout)
            }
        }
        LoginItemSetting()
    }
}

private struct PointerDPISettings: View {
    @EnvironmentObject private var core: HelperLink
    @EnvironmentObject private var store: ConfigStore
    @ViewState private var reference = ""
    @ViewState private var target = ""
    @ViewState private var error: String?
    @ViewState private var showReference = false
    private let presets = [800, 1200, 1600, 2400, 3200, 6400]

    var body: some View {
        Card {
            HStack {
                Text(L("Sensibilidade em DPI", "DPI sensitivity")).font(.headline)
                Spacer()
                if let dpi = store.config.pointer.equivalentDPI {
                    Text("\(dpi)").font(.headline.monospacedDigit()).foregroundStyle(pulsoAccent)
                }
            }
            Text(L("DPI equivalente ajusta a velocidade pelo macOS.", "Equivalent DPI adjusts pointer speed through macOS."))
                .font(.callout).foregroundStyle(.secondary)
            if store.config.pointer.acceleration {
                Button(L("Usar sensibilidade constante", "Use consistent sensitivity")) {
                    store.config.pointer.acceleration = false
                }
                .help(L("Desativa a aceleração para escolher um DPI equivalente.", "Turns off acceleration to choose equivalent DPI."))
            } else if let referenceDPI = store.config.pointer.referenceDPI {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 74))], spacing: 8) {
                    ForEach(presets, id: \.self) { dpi in
                        Button("\(dpi)") { apply(dpi) }
                            .buttonStyle(.bordered)
                            .frame(maxWidth: .infinity)
                            .tint(dpi == store.config.pointer.equivalentDPI ? pulsoAccent : Color.secondary)
                            .disabled(Double(dpi) < Double(referenceDPI) / 4 || dpi > referenceDPI * 4)
                    }
                }
                HStack(spacing: 10) {
                    Text(L("Personalizado", "Custom"))
                    Spacer()
                    TextField(L("DPI equivalente", "Equivalent DPI"), text: $target)
                        .textFieldStyle(.roundedBorder).frame(width: 100)
                        .accessibilityLabel(Text(L("DPI equivalente desejado", "Desired equivalent DPI")))
                        .onSubmit(saveTarget)
                    Button(L("Aplicar", "Apply"), action: saveTarget)
                        .buttonStyle(.borderedProminent)
                }
                Text(L("Intervalo de \(max(1, Int(ceil(Double(referenceDPI) / 4)))) a \(referenceDPI * 4) · referência de \(referenceDPI) DPI.",
                       "Range \(max(1, Int(ceil(Double(referenceDPI) / 4))))–\(referenceDPI * 4) · reference \(referenceDPI) DPI."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Divider()
            DisclosureGroup(L("DPI físico de referência", "Mouse hardware DPI reference"), isExpanded: $showReference) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L("Informe o DPI selecionado no botão do mouse. Depois escolha a sensibilidade nos botões acima. Alterar esta referência mantém a velocidade atual.",
                           "Enter the DPI selected using your mouse button. Then choose sensitivity using the buttons above. Editing this reference keeps your current speed."))
                        .font(.callout).foregroundStyle(.secondary)
                    HStack {
                        TextField(L("Ex. 1600", "e.g. 1600"), text: $reference)
                            .textFieldStyle(.roundedBorder).frame(width: 100)
                            .accessibilityLabel(Text(L("DPI de referência do mouse", "Mouse reference DPI")))
                            .onSubmit(saveReference)
                        Button(L("Salvar referência", "Save reference"), action: saveReference)
                        Spacer()
                    }
                }
                .padding(.top, 8)
            }
            .font(.callout)
            if let error {
                Label(error, systemImage: "exclamationmark.circle")
                    .font(.callout).foregroundStyle(.red)
            }
        }
        .onAppear {
            reference = store.config.pointer.referenceDPI.map(String.init) ?? ""
            showReference = store.config.pointer.referenceDPI == nil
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
        guard let dpi = Int(value), PointerSettings.referenceDPIRange.contains(dpi) else {
            error = L("Informe um DPI entre 50 e 50000.", "Enter a DPI between 50 and 50000.")
            return
        }
        store.config.pointer.referenceDPI = dpi
        store.flush()
        reference = String(dpi)
        refreshTarget()
        error = nil
        showReference = false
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
        store.flush()
        core.reapplyPointer()
        refreshTarget()
        error = nil
    }

    private func refreshTarget() {
        target = store.config.pointer.equivalentDPI.map(String.init) ?? ""
    }
}
