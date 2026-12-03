import AppKit
import MacInputMapperShared
import SwiftUI

struct ButtonsPage: View {
    @EnvironmentObject private var core: HelperLink
    @EnvironmentObject private var store: ConfigStore
    @ViewState private var devices: [DetectedDevice] = []

    private var triggers: [Trigger] { store.config.triggers.filter { !$0.isKeyboard } }

    var body: some View {
        HStack(spacing: 12) {
            PageHeader(title: L("Mouse", "Mouse"),
                       subtitle: L("Configure os botões extras e seus gestos.", "Configure extra buttons and their gestures."))
            Spacer()
            Button {
                if core.learning {
                    core.cancelLearning()
                } else {
                    core.startLearning { store.addTrigger($0) }
                }
            } label: {
                Label(core.learning ? L("Cancelar", "Cancel") : L("Detectar botão", "Detect button"),
                      systemImage: core.learning ? "xmark" : "plus")
            }
            .buttonStyle(.borderedProminent)
            .disabled(!core.running)
        }
        .onAppear { devices = DetectedDevice.read(usage: 2) }
        DeviceSummary(devices: devices, symbol: "computermouse")
        if core.learning {
            Card {
                Label(L("Pressione um botão extra do mouse.", "Press an extra mouse button."), systemImage: "cursorarrow.click")
                    .foregroundStyle(pulsoAccent)
            }
        }
        if triggers.isEmpty {
            Card {
                Text(L("Nenhum botão adicionado", "No added buttons"))
                    .font(.headline)
            }
        } else {
            MappingSection(count: triggers.count)
            ForEach(triggers, id: \.self) { trigger in
                TriggerCard(trigger: trigger, profile: nil)
            }
        }
    }
}

struct TriggerCard: View {
    @EnvironmentObject var store: ConfigStore
    let trigger: Trigger
    let profile: String?
    @ViewState private var expanded = false

    private var hasAdvancedAction: Bool {
        let advancedKinds = [.doubleClick, .hold] + (trigger.isKeyboard ? [] : ClickKind.drags)
        return advancedKinds.contains { store.action(trigger, $0, profile: profile) != nil }
    }

    private var title: String { store.specialKey(for: trigger)?.title ?? trigger.title }

    var body: some View {
        Card {
            HStack(spacing: 11) {
                if trigger.isKeyboard {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .padding(.horizontal, 12).frame(minWidth: 48, minHeight: 38)
                        .background(pulsoSelection, in: RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(pulsoLine))
                        .foregroundStyle(pulsoAccent)
                } else {
                    Image(systemName: trigger.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .frame(width: 35, height: 35)
                    .background(pulsoSelection, in: RoundedRectangle(cornerRadius: 8))
                    .foregroundStyle(pulsoAccent)
                    .accessibilityHidden(true)
                }
                VStack(alignment: .leading, spacing: 2) {
                    if !trigger.isKeyboard {
                        Text(trigger.title).font(.system(size: 14, weight: .semibold))
                    }
                    if store.specialKey(for: trigger) != nil {
                        Text(L("Detectado: \(trigger.title)", "Detected: \(trigger.title)"))
                            .font(.caption.monospaced()).foregroundStyle(.secondary)
                    }
                    Text(rowTitle(.click)).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                ActionMenu(trigger: trigger, kind: .click, profile: profile)
                if profile == nil {
                    Menu {
                        Button(role: .destructive) { store.removeTrigger(trigger) } label: {
                            Label(L("Remover", "Remove"), systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .menuStyle(.borderlessButton)
                    .fixedSize()
                    .accessibilityLabel(L("Opções de \(title)", "\(title) options"))
                }
            }
            DisclosureGroup(isExpanded: $expanded) {
                VStack(spacing: 10) {
                    ForEach([ClickKind.doubleClick, .hold]) { kind in
                        actionRow(kind)
                    }
                    if !trigger.isKeyboard {
                        Divider()
                        ForEach(ClickKind.drags) { kind in actionRow(kind) }
                        Button(L("Aplicar gestos de Mission Control", "Apply Mission Control gestures"), action: applyDragPreset)
                            .buttonStyle(.link)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(.top, 10)
            } label: {
                Text(trigger.isKeyboard ? L("Duplo toque e pressão longa", "Double press and hold")
                     : L("Duplo clique, pressão longa e gestos", "Double click, hold and gestures"))
                    .foregroundStyle(.secondary)
                    .font(.callout)
            }
        }
        .onAppear { expanded = hasAdvancedAction }
    }

    private func actionRow(_ kind: ClickKind) -> some View {
        SettingRow(title: rowTitle(kind), symbol: kind.symbol) {
            ActionMenu(trigger: trigger, kind: kind, profile: profile)
        }
    }

    private func rowTitle(_ kind: ClickKind) -> String {
        guard trigger.isKeyboard else { return kind.title }
        if kind == .click { return L("Pressionar", "Press") }
        if kind == .doubleClick { return L("Pressionar duas vezes", "Press twice") }
        return kind.title
    }

    /// Igual aos gestos de quatro dedos do trackpad.
    private func applyDragPreset() {
        store.setAction(.missionControl, trigger, .dragUp, profile: profile)
        store.setAction(.appExpose, trigger, .dragDown, profile: profile)
        store.setAction(.spaceRight, trigger, .dragLeft, profile: profile)
        store.setAction(.spaceLeft, trigger, .dragRight, profile: profile)
    }
}

struct ActionMenu: View {
    @EnvironmentObject var store: ConfigStore
    let trigger: Trigger
    let kind: ClickKind
    let profile: String?
    @ViewState private var choosing = false

    private var current: Action? { store.action(trigger, kind, profile: profile) }
    private var defaultTitle: String { profile == nil ? L("Padrão do sistema", "System default") : L("Igual ao geral", "Same as global") }

    var body: some View {
        Button {
            choosing = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: current?.symbol ?? "circle.dashed")
                    .foregroundStyle(.secondary)
                Text(current?.title ?? defaultTitle)
                    .lineLimit(1)
            }
            .padding(.horizontal, 2)
        }
        .buttonStyle(.bordered)
        .help(current?.title ?? defaultTitle)
        .accessibilityLabel(current?.title ?? defaultTitle)
        .sheet(isPresented: $choosing) {
            ActionPicker(current: current, defaultTitle: defaultTitle) { action in
                store.setAction(action, trigger, kind, profile: profile)
                choosing = false
            } cancel: {
                choosing = false
            }
        }
    }
}

struct ShortcutRecorder: View {
    let done: (KeyCombo?) -> Void
    @ViewState private var monitor: Any?

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "keyboard")
                .font(.system(size: 40, weight: .light))
                .foregroundStyle(Color.accentColor)
            Text(L("Aperte o atalho", "Press the shortcut")).font(.title3.bold())
            Text(L("Por exemplo ⌘⇧4. Esc cancela.", "For example ⌘⇧4. Esc cancels."))
                .foregroundStyle(.secondary)
            Button(L("Cancelar", "Cancel")) { done(nil) }
        }
        .padding(32)
        .frame(width: 320)
        .onAppear {
            monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
                if event.keyCode == 53 {
                    done(nil)
                    return nil
                }
                let all = event.cgEvent?.flags ?? []
                let flags = all.intersection([.maskCommand, .maskShift, .maskControl, .maskAlternate])
                // Setas, F1... viram caracteres privados do Unicode em charactersIgnoringModifiers.
                let typed = event.charactersIgnoringModifiers?.uppercased() ?? ""
                let key = KeyNames.specialName(forKeyCode: event.keyCode) ?? (typed.isEmpty ? "?" : typed)
                done(KeyCombo(keyCode: event.keyCode, modifiers: flags.rawValue, display: KeyNames.symbols(for: flags) + key))
                return nil
            }
        }
        .onDisappear {
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = nil
        }
    }
}
