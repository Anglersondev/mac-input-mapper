import AppKit
import ServiceManagement
import MacInputMapperShared
import SwiftUI
import UniformTypeIdentifiers

struct ScrollPage: View {
    @EnvironmentObject var store: ConfigStore

    var body: some View {
        PageHeader(title: L("Rolagem", "Scrolling"),
                   subtitle: L("Vale só para a rodinha do mouse. O trackpad e o Magic Mouse continuam como estão.", "Applies only to the mouse wheel. Trackpad and Magic Mouse stay as they are."))
        Card {
            SettingRow(title: L("Rolagem suave", "Smooth scrolling"), detail: L("Desliza como no trackpad em vez de pular de linha em linha.", "Glides like a trackpad instead of jumping line by line."), symbol: "wind") {
                Toggle(L("Rolagem suave", "Smooth scrolling"), isOn: $store.config.scroll.smooth).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            SettingRow(title: L("Inverter direção", "Reverse direction"), detail: L("Rodinha para baixo sobe a página.", "Wheel down scrolls the page up."), symbol: "arrow.up.arrow.down") {
                Toggle(L("Inverter direção", "Reverse direction"), isOn: $store.config.scroll.reverse).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            // %.3g: 1,25 aparecia como "1.2×" com %.2g.
            SettingRow(title: L("Velocidade", "Speed"), detail: String(format: "%.3g×", store.config.scroll.speed), symbol: "speedometer") {
                HStack {
                    Image(systemName: "tortoise").foregroundStyle(.secondary).accessibilityHidden(true)
                    Slider(value: $store.config.scroll.speed, in: ScrollSettings.speedRange, step: 0.25)
                        .frame(width: 200)
                        .accessibilityLabel(Text(L("Velocidade da rolagem", "Scrolling speed")))
                        .accessibilityValue(Text(String(format: "%.3g×", store.config.scroll.speed)))
                    Image(systemName: "hare").foregroundStyle(.secondary).accessibilityHidden(true)
                }
            }
        }
        Card {
            SettingRow(title: L("Zoom de página", "Page zoom"),
                       detail: L("Nos navegadores, segure a tecla e gire a rodinha: para cima aumenta, para baixo diminui.",
                                 "In web browsers, hold the key and turn the wheel: up enlarges, down shrinks."),
                       symbol: "plus.magnifyingglass") {
                Toggle(L("Zoom de página", "Page zoom"), isOn: $store.config.scroll.pageZoom).toggleStyle(.switch).labelsHidden()
            }
            if store.config.scroll.pageZoom {
                Divider()
                SettingRow(title: L("Tecla", "Key"), detail: L("Segurada junto com a rodinha.", "Held while turning the wheel."), symbol: "command") {
                    Picker(L("Tecla", "Key"), selection: $store.config.scroll.pageZoomModifier) {
                        Text(L("⌃ Control", "⌃ Control")).tag(PageZoomModifier.control)
                        Text(L("⌥ Option", "⌥ Option")).tag(PageZoomModifier.option)
                        Text(L("⌘ Command", "⌘ Command")).tag(PageZoomModifier.command)
                    }
                    .labelsHidden()
                    .frame(width: 160)
                }
                Divider()
                SettingRow(title: L("Inverter direção do zoom", "Reverse zoom direction"),
                           detail: L("Rodinha para baixo aumenta e para cima diminui.", "Wheel down enlarges and wheel up shrinks."),
                           symbol: "arrow.up.arrow.down") {
                    Toggle(L("Inverter direção do zoom", "Reverse zoom direction"), isOn: $store.config.scroll.pageZoomReverse).toggleStyle(.switch).labelsHidden()
                }
                Divider()
                SettingRow(title: L("Voltar ao normal sozinho", "Reset automatically"),
                           detail: L("A página volta ao tamanho normal ao recarregar (⌘R), fechar ou trocar de aba.",
                                     "The page returns to normal size when you reload (⌘R), close or switch tabs."),
                           symbol: "arrow.uturn.backward") {
                    Toggle(L("Voltar ao normal sozinho", "Reset automatically"), isOn: $store.config.scroll.pageZoomReset).toggleStyle(.switch).labelsHidden()
                }
            }
        }
    }
}

struct AppsPage: View {
    @EnvironmentObject var store: ConfigStore
    @ViewState private var selected: String?

    var body: some View {
        PageHeader(title: L("Por app", "Per app"),
                   subtitle: L("Defina ações específicas para cada aplicativo.", "Set actions for individual apps."))
        Card {
            if store.config.profiles.isEmpty {
                Text(L("Nenhum app ainda. Exemplo: no Photoshop, o botão lateral pode virar ⌘Z.", "No apps yet. Example: in Photoshop, a side button could become ⌘Z."))
                    .foregroundStyle(.secondary)
            }
            ForEach(store.config.profiles) { profile in
                HStack(spacing: 10) {
                    Image(nsImage: NSWorkspace.shared.icon(forFile: profile.path))
                        .resizable()
                        .frame(width: 26, height: 26)
                    Text(profile.name)
                    Spacer()
                    if selected == profile.id {
                        Image(systemName: "checkmark").foregroundStyle(Color.accentColor)
                    }
                    Button(role: .destructive) {
                        store.config.profiles.removeAll { $0.id == profile.id }
                        if selected == profile.id { selected = nil }
                    } label: {
                        Image(systemName: "trash")
                    }
                    .buttonStyle(.borderless)
                    .help(L("Remover este app", "Remove this app"))
                    .accessibilityLabel(Text(L("Remover \(profile.name)", "Remove \(profile.name)")))
                }
                .contentShape(Rectangle())
                .onTapGesture { selected = profile.id }
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(selected == profile.id ? [.isButton, .isSelected] : .isButton)
                .accessibilityAction { selected = profile.id }
                Divider()
            }
            Button {
                addApp()
            } label: {
                Label(L("Adicionar app…", "Add app…"), systemImage: "plus")
            }
        }
        if let selected, let profile = store.config.profiles.first(where: { $0.id == selected }) {
            Text(L("Mapeamentos em \(profile.name)", "Mappings in \(profile.name)"))
                .font(.title2.bold())
                .padding(.top, 8)
            ForEach(store.config.triggers, id: \.self) { trigger in
                TriggerCard(trigger: trigger, profile: profile.bundleID)
            }
        }
    }

    private func addApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = L("Adicionar", "Add")
        guard panel.runModal() == .OK, let url = panel.url,
              let id = Bundle(url: url)?.bundleIdentifier else { return }
        if !store.config.profiles.contains(where: { $0.bundleID == id }) {
            let name = FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
            store.config.profiles.append(AppProfile(bundleID: id, name: name, path: url.path))
        }
        selected = id
    }
}

struct DiagnosticsPage: View {
    @EnvironmentObject var core: HelperLink

    var body: some View {
        PageHeader(title: L("Sinais de entrada", "Input signals"),
                   subtitle: L("Aperte um botão do mouse ou uma tecla especial e veja o sinal recebido.", "Press a mouse button or a special keyboard key to see its signal."))
        Card {
            Text(L("Mouses conectados", "Connected mice")).font(.headline)
            if core.devices.isEmpty {
                Text(core.status.hidReady
                     ? L("Nenhum mouse encontrado.", "No mouse found.")
                     : L("O leitor de entrada do Helper está indisponível.", "The helper’s input reader is unavailable."))
                    .foregroundStyle(.secondary)
            }
            ForEach(core.devices) { device in
                SettingRow(title: device.name, symbol: "computermouse") {
                    Text("\(device.transport) · \(device.ids)")
                        .font(.caption.monospaced())
                        .foregroundStyle(.secondary)
                }
            }
        }
        Card {
            HStack {
                Text(L("Sinais recebidos", "Received signals")).font(.headline)
                Spacer()
                Button(L("Copiar", "Copy")) {
                    let text = core.log.map(\.text).joined(separator: "\n")
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text, forType: .string)
                }
                Button(L("Limpar", "Clear")) { core.clearLog() }
            }
            if core.log.isEmpty {
                Text(L("Aperte um botão do mouse ou uma tecla especial…", "Press a mouse button or a special key…")).foregroundStyle(.secondary)
            }
            ForEach(core.log.reversed()) { line in
                Text(line.text)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        Card {
            Label(L("Como ler", "How to read this"), systemImage: "lightbulb").font(.headline)
            Text(LocalizedStringKey(L("**HID** é o sinal observado do mouse. **macOS** é o evento que o sistema gerou.\n\nSe o botão aparece como **clique de mouse** ou **HID tecla/mídia**, tente Detectar botão na aba Botões. Se não aparecer um sinal HID correspondente, esta versão pode não reconhecer a interface proprietária do mouse.\n\nPor privacidade, letras e números sem ⌘, ⌃ ou ⌥ aparecem como **tecla de texto**: podem ser digitação de um teclado que usa o mesmo receptor do mouse. Detectar botão continua reconhecendo essas teclas.", "**HID** is the signal observed from the mouse. **macOS** is the event generated by the system.\n\nIf a button appears as a **mouse click** or **HID key/media signal**, try Detect button in the Buttons tab. If no corresponding HID signal appears, this version may not recognize the mouse's proprietary interface.\n\nFor privacy, letters and digits without ⌘, ⌃ or ⌥ show up as **text key**: they may be typing from a keyboard that shares the mouse's receiver. Detect button still recognizes these keys.")))
                .font(.callout)
                .foregroundStyle(.secondary)
        }
        .onAppear { core.diagnosticsOn = true }
        .onDisappear { core.diagnosticsOn = false }
    }
}

struct GeneralPage: View {
    @EnvironmentObject var core: HelperLink
    @EnvironmentObject var store: ConfigStore

    var body: some View {
        PageHeader(title: L("Geral", "General"))
        Card {
            SettingRow(title: L("Ativar Mac Input Mapper", "Enable Mac Input Mapper"), detail: L("Desligado, o mouse volta a funcionar como antes.", "When off, your mouse works as it did before."), symbol: "power") {
                Toggle(L("Ativar Mac Input Mapper", "Enable Mac Input Mapper"), isOn: $store.config.enabled).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            SettingRow(title: L("Ícone na barra de menus", "Menu bar icon"), detail: L("No topo da tela, ao lado do relógio.", "At the top of the screen, next to the clock."), symbol: "menubar.rectangle") {
                Toggle(L("Ícone na barra de menus", "Menu bar icon"), isOn: $store.config.showMenuBarIcon).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            SettingRow(title: L("Ícone no Dock", "Dock icon"), detail: L("Na barra de apps, embaixo, enquanto os ajustes estão abertos.", "In the Dock at the bottom, while settings are open."), symbol: "dock.rectangle") {
                Toggle(L("Ícone no Dock", "Dock icon"), isOn: $store.config.showDockIcon).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            SettingRow(title: L("Idioma", "Language"),
                       detail: L("O app reabre para aplicar o idioma.", "Mac Input Mapper reopens to apply the selected language."),
                       symbol: "globe") {
                Picker(L("Idioma", "Language"), selection: Binding(
                    get: { store.config.language },
                    set: { new in
                        guard new != store.config.language else { return }
                        store.config.language = new
                        // A janela nova lê o idioma do disco: grava antes de reabrir.
                        store.flush()
                        if !store.saveFailed { core.relaunchEverything() }
                    })) {
                    Text("English").tag("en")
                    Text("Português (Brasil)").tag("pt")
                }
                .labelsHidden()
                .fixedSize()
            }
            if !store.config.showMenuBarIcon {
                Label(L("Sem o ícone, o Mac Input Mapper continua funcionando. Para voltar aqui, abra o Mac Input Mapper pelo Spotlight ou pela pasta Aplicativos.", "Without the icon, Mac Input Mapper keeps working. To get back here, open Mac Input Mapper from Spotlight or the Applications folder."),
                      systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        LoginItemSetting()
        Card {
            SettingRow(title: L("Memória do Helper", "Helper memory"),
                       detail: L("É só isso que fica rodando quando você fecha esta janela. Ela mesma sai da memória por completo.", "This is all that keeps running when you close this window. The window itself leaves memory completely."),
                       symbol: "memorychip") {
                Text(core.connected ? String(format: "%.1f MB", core.status.memoryMB) : "…").monospacedDigit()
            }
        }
        HStack {
            Spacer()
            Button(L("Desligar o Mac Input Mapper por completo", "Turn off Mac Input Mapper completely")) {
                core.quitHelper()
                NSApp.terminate(nil)
            }
            .help(L("Fecha o Helper e esta janela. Com “Abrir ao ligar o Mac”, ele volta no próximo login.", "Quits the helper and this window. With “Open at login” on, it comes back at the next login."))
        }
    }
}
