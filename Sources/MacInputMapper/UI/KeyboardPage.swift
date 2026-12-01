import MacInputMapperShared
import SwiftUI

struct KeyboardPage: View {
    @EnvironmentObject private var core: HelperLink
    @EnvironmentObject private var store: ConfigStore
    @State private var selected: Trigger?
    @State private var recording = false
    @State private var showKeyPicker = false
    @State private var devices: [DetectedDevice] = []

    private var triggers: [Trigger] { store.config.triggers.filter(\.isKeyboard) }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            PageHeader(title: L("Teclado", "Keyboard"),
                       subtitle: L("Configure teclas e atalhos globais.", "Configure global keys and shortcuts."))
            Spacer()
            Button {
                learn(screenshot: false)
            } label: {
                Label(L("Gravar tecla", "Record key"), systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
            .disabled(!core.running || recording)
            .onChange(of: core.learning) { recording = $0 }

            Button(L("Teclado visual", "Keyboard layout")) { showKeyPicker = true }
                .disabled(recording)
                .sheet(isPresented: $showKeyPicker) {
                    PhysicalKeyPicker(mapped: triggers) { trigger in
                        add(trigger, screenshot: false)
                        showKeyPicker = false
                    } cancel: {
                        showKeyPicker = false
                    }
                }

            Menu {
                Button(L("Gravar tecla para captura de região", "Record a key to capture a region")) { learn(screenshot: true) }
                    .disabled(!core.running)
                Button(L("Usar F9 para captura de região", "Use F9 to capture a region")) {
                    add(.key(code: 101, modifiers: 0), screenshot: true)
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.borderlessButton)
            .fixedSize()
            .disabled(recording)
            .accessibilityLabel(L("Opções de captura de tela", "Screenshot options"))
        }
        .onAppear { devices = DetectedDevice.read(usage: 6) }
        DeviceSummary(devices: devices, symbol: "keyboard")
        if recording {
            Card {
                SettingRow(title: L("Pressione uma tecla ou atalho", "Press a key or shortcut"),
                           detail: L("A gravação termina após 30 segundos.", "Recording ends after 30 seconds."),
                           symbol: "keyboard.badge.ellipsis") {
                    Button(L("Cancelar", "Cancel"), action: core.cancelLearning)
                }
            }
        }
        if triggers.isEmpty {
            Card {
                SettingRow(title: L("Nenhuma tecla mapeada", "No mapped keys"),
                           detail: L("Grave uma tecla ou escolha no teclado visual.", "Record a key or choose one from the keyboard layout."),
                           symbol: "keyboard") {
                    Button(L("Escolher tecla", "Choose key")) { showKeyPicker = true }
                        .disabled(recording)
                }
            }
        } else {
            MappingSection(count: triggers.count)
            ForEach(triggers, id: \.self) { trigger in
                TriggerCard(trigger: trigger, profile: nil)
            }
        }
        if selected == .key(code: 101, modifiers: 0) || devices.contains(where: { $0.vendor == 0x046D && $0.product == 0xB377 }) {
            Text(L("No Pebble K380s, use Fn + câmera para gerar F9 no modo de ações.",
                   "On Pebble K380s, use Fn + camera to send F9 in action mode."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }

    private func learn(screenshot: Bool) {
        recording = true
        core.startLearning(keyboard: true) { trigger in
            add(trigger, screenshot: screenshot)
            recording = false
        }
    }

    private func add(_ trigger: Trigger, screenshot: Bool) {
        store.addTrigger(trigger)
        if screenshot { store.setAction(.screenshotRegion, trigger, .click) }
        selected = trigger
    }
}
