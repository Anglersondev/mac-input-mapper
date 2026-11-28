import AppKit
import ServiceManagement
import MouseMapperMacShared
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
    }
}

struct AppsPage: View {
    @EnvironmentObject var store: ConfigStore
    @ViewState private var selected: String?

    var body: some View {
        PageHeader(title: L("Por app", "Per app"),
                   subtitle: L("Botões diferentes em apps específicos. O que você não mudar aqui segue a configuração geral.", "Different buttons in specific apps. Anything you don't change here follows the general settings."))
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
            Text(L("Botões no \(profile.name)", "Buttons in \(profile.name)"))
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
        PageHeader(title: L("O que o mouse envia", "What the mouse sends"),
                   subtitle: L("Aperte os botões do mouse e veja como cada um chega ao Mac.", "Press your mouse buttons and see how each one reaches the Mac."))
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
                Text(L("Aperte um botão do mouse…", "Press a mouse button…")).foregroundStyle(.secondary)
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
    @ViewState private var loginError: String?

    var body: some View {
        PageHeader(title: L("Geral", "General"))
        Card {
            SettingRow(title: L("Ativar Mouse Mapper Mac", "Enable Mouse Mapper Mac"), detail: L("Desligado, o mouse volta a funcionar como antes.", "When off, your mouse works as it did before."), symbol: "power") {
                Toggle(L("Ativar Mouse Mapper Mac", "Enable Mouse Mapper Mac"), isOn: $store.config.enabled).toggleStyle(.switch).labelsHidden()
            }
            Divider()
            SettingRow(title: L("Abrir ao ligar o Mac", "Open at login"), detail: L("Liga só o Helper, sem abrir esta janela.", "Starts only the Helper, without opening this window."), symbol: "sunrise") {
                Toggle(L("Abrir ao ligar o Mac", "Open at login"), isOn: Binding(get: { core.launchAtLogin }, set: setLaunchAtLogin))
                    .toggleStyle(.switch).labelsHidden()
            }
            if core.launchAtLoginNeedsApproval || loginError != nil {
                HStack(alignment: .firstTextBaseline) {
                    Label(loginError ?? L("O macOS precisa da sua aprovação em Itens de Início.", "macOS needs your approval in Login Items."),
                          systemImage: "exclamationmark.circle")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button(L("Abrir Itens de Início", "Open Login Items"), action: core.openLoginItemsSettings)
                        .buttonStyle(.link)
                        .font(.caption)
                }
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
                       detail: L("Automático segue o idioma do Mac. Trocar reabre o app.", "Automatic follows your Mac's language. Changing it reopens the app."),
                       symbol: "globe") {
                Picker(L("Idioma", "Language"), selection: Binding(
                    get: { store.config.language },
                    set: { new in
                        guard new != store.config.language else { return }
                        store.config.language = new
                        // A janela nova lê o idioma do disco: grava antes de reabrir.
                        store.flush()
                        core.relaunchEverything()
                    })) {
                    Text(L("Automático", "Automatic")).tag("auto")
                    Text("Português").tag("pt")
                    Text("English").tag("en")
                }
                .labelsHidden()
                .fixedSize()
            }
            if !store.config.showMenuBarIcon {
                Label(L("Sem o ícone, o Mouse Mapper Mac continua funcionando. Para voltar aqui, abra o Mouse Mapper Mac pelo Spotlight ou pela pasta Aplicativos.", "Without the icon, Mouse Mapper Mac keeps working. To get back here, open Mouse Mapper Mac from Spotlight or the Applications folder."),
                      systemImage: "info.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        Card {
            SettingRow(title: L("Memória do Helper", "Helper memory"),
                       detail: L("É só isso que fica rodando quando você fecha esta janela. Ela mesma sai da memória por completo.", "This is all that keeps running when you close this window. The window itself leaves memory completely."),
                       symbol: "memorychip") {
                Text(core.connected ? String(format: "%.1f MB", core.status.memoryMB) : "…").monospacedDigit()
            }
        }
        HStack {
            Spacer()
            Button(L("Desligar o Mouse Mapper Mac por completo", "Turn off Mouse Mapper Mac completely")) {
                core.quitHelper()
                NSApp.terminate(nil)
            }
            .help(L("Fecha o Helper e esta janela. Com “Abrir ao ligar o Mac”, ele volta no próximo login.", "Quits the helper and this window. With “Open at login” on, it comes back at the next login."))
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            try core.setLaunchAtLogin(on)
            loginError = nil
        } catch {
            NSSound.beep()
            loginError = L("Não foi possível mudar: \(error.localizedDescription)", "Could not change it: \(error.localizedDescription)")
        }
    }
}
