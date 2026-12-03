import MacInputMapperShared
import SwiftUI

struct KeyboardPage: View {
    @EnvironmentObject private var core: HelperLink
    @EnvironmentObject private var store: ConfigStore
    @ViewState private var recording = false
    @ViewState private var showKeyboard = true
    @ViewState private var editing: Trigger?
    @ViewState private var devices: [DetectedDevice] = []
    @ViewState private var recordingKey: SpecialKey?
    @ViewState private var showFunctionKeys = false

    private var triggers: [Trigger] { store.config.triggers.filter(\.isKeyboard) }

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            PageHeader(title: L("Teclado", "Keyboard"),
                       subtitle: L("Detecte a tecla real e escolha sua ação global.", "Detect the actual key and choose its global action."))
            Spacer()
            Button {
                learn(screenshot: false)
            } label: {
                Label(recording ? L("Detectando…", "Detecting…") : L("Detectar tecla", "Detect key"), systemImage: "record.circle")
            }
            .buttonStyle(.borderedProminent)
            .disabled(!core.running || recording)
            .onChange(of: core.learning) { recording = $0 }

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
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Text(L("Teclas especiais", "Special keys")).font(.headline)
                Text(L("Clique no ícone e pressione a tecla correspondente no seu teclado, sem Fn. O app grava o sinal real, mesmo com outro aplicativo em foco.",
                       "Click an icon and press that key on your keyboard, without Fn. The app records its actual signal, even while another app has focus."))
                    .font(.callout).foregroundStyle(.secondary)
                SpecialKeysRow { key in learn(screenshot: false, specialKey: key) }
                    .disabled(!core.running || recording)
                Label(L("Global: funciona em todos os aplicativos. Use Por app para definir exceções.",
                        "Global: works across applications. Use Per app to set exceptions."), systemImage: "globe")
                    .font(.caption).foregroundStyle(.secondary)
                if !core.status.specialKeysReady {
                    Text(L("Para ler os sinais especiais do teclado, permita Monitoramento de Entrada ao Helper nos Ajustes do Sistema.",
                           "To read special keyboard signals, allow Input Monitoring for the helper in System Settings."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if devices.contains(where: { $0.vendor == 0x046D && $0.product == 0xB377 }) {
                    Text(L("Pebble K380s: Fn + Esc alterna entre ícones e F1–F12. Os botões 1/2/3 (Easy-Switch) trocam a conexão do teclado e não são teclas de ação remapeáveis.",
                           "Pebble K380s: Fn + Esc switches between icons and F1–F12. The 1/2/3 buttons (Easy-Switch) change the keyboard connection and are not remappable action keys."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        Card {
            DisclosureGroup(L("Teclado visual", "Visual keyboard"), isExpanded: $showKeyboard) {
                VStack(alignment: .leading, spacing: 12) {
                    Toggle(L("Mostrar F1–F12", "Show F1–F12"), isOn: $showFunctionKeys)
                        .font(.caption)
                    PhysicalKeyboard(mapped: triggers, showFunctionKeys: showFunctionKeys) { trigger in editing = trigger }
                        .disabled(recording)
                    Text(L("Clique em uma tecla para configurar. Para ABNT2, ISO, teclas especiais ou combinações, use Detectar tecla.",
                           "Click a key to configure it. For ABNT2, ISO, special keys or combinations, use Detect key."))
                        .font(.caption).foregroundStyle(.secondary)
                }
                .padding(.top, 12)
            }
            .font(.callout.weight(.medium))
        }
        .sheet(isPresented: Binding(get: { editing != nil }, set: { if !$0 { editing = nil } })) {
            if let trigger = editing {
                ActionPicker(current: store.action(trigger, .click), defaultTitle: L("Padrão do sistema", "System default")) { action in
                    store.addTrigger(trigger)
                    store.setAction(action, trigger, .click)
                    editing = nil
                } cancel: {
                    editing = nil
                }
            }
        }
        if recording {
            Card {
                SettingRow(title: recordingKey.map { L("Pressione \($0.title)", "Press \($0.title)") }
                            ?? L("Pressione uma tecla ou atalho", "Press a key or shortcut"),
                           detail: L("Mude de aplicativo com o mouse para não gravar o atalho de troca. A gravação termina após 30 segundos.", "Switch apps with the mouse to avoid recording the switching shortcut. Recording ends after 30 seconds."),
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
                    Button(L("Mostrar teclado", "Show keyboard")) { showKeyboard = true }
                        .disabled(recording)
                }
            }
        } else {
            MappingSection(count: triggers.count)
            ForEach(triggers, id: \.self) { trigger in
                TriggerCard(trigger: trigger, profile: nil)
            }
        }
    }

    private func learn(screenshot: Bool, specialKey: SpecialKey? = nil) {
        recordingKey = specialKey
        recording = true
        core.startLearning(keyboard: true) { trigger in
            add(trigger, screenshot: screenshot)
            if let specialKey { store.label(specialKey, for: trigger) }
            if !screenshot { editing = trigger }
            recording = false
        }
    }

    private func add(_ trigger: Trigger, screenshot: Bool) {
        store.addTrigger(trigger)
        if screenshot { store.setAction(.screenshotRegion, trigger, .click) }
    }
}
