import AppKit
import MacInputMapperShared
import SwiftUI
import UniformTypeIdentifiers

struct ActionPicker: View {
    let current: Action?
    let defaultTitle: String
    let select: (Action?) -> Void
    let cancel: () -> Void

    private enum Input { case shortcut, url, text }
    @ViewState private var query = ""
    @ViewState private var input: Input?
    @ViewState private var content = ""

    var body: some View {
        Group {
            switch input {
            case .shortcut:
                ShortcutRecorder { combo in
                    if let combo { select(.shortcut(combo)) } else { input = nil }
                }
            case .url, .text:
                inputEditor
            case nil:
                catalog
            }
        }
        .tint(pulsoAccent)
    }

    private var catalog: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L("Escolher ação", "Choose action")).font(.title2.weight(.semibold))
                Spacer()
                Button(L("Cancelar", "Cancel"), action: cancel)
                    .keyboardShortcut(.cancelAction)
            }
            .padding(17)
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                TextField(L("Buscar ações", "Search actions"), text: $query)
                    .textFieldStyle(.plain)
                if !query.isEmpty {
                    Button { query = "" } label: { Image(systemName: "xmark.circle.fill") }
                        .buttonStyle(.plain)
                        .foregroundStyle(.secondary)
                        .accessibilityLabel(L("Limpar busca", "Clear search"))
                }
            }
            .padding(8)
            .background(Color(nsColor: .controlBackgroundColor), in: RoundedRectangle(cornerRadius: 5))
            .padding(.horizontal, 17)
            .padding(.bottom, 12)
            Divider()
            List {
                if matches(defaultTitle) {
                    entry(defaultTitle, symbol: "circle.dashed", selected: current == nil) { select(nil) }
                }
                if customMatches {
                    Section(L("Personalizado", "Custom")) {
                        option(L("Gravar tecla ou atalho…", "Record a key or shortcut…"), "command") { open(.shortcut) }
                        option(L("Abrir aplicativo…", "Open app…"), "app") { pickApp() }
                        option(L("Abrir site…", "Open website…"), "link") { open(.url) }
                        option(L("Inserir texto…", "Insert text…"), "text.cursor") { open(.text) }
                    }
                }
                if !hasResults {
                    Text(L("Nenhuma ação encontrada", "No actions found"))
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(groups.enumerated()), id: \.offset) { _, group in
                    let filtered = group.1.filter { matches($0.title) || matches(group.0) }
                    if !filtered.isEmpty {
                        Section(group.0) {
                            ForEach(filtered, id: \.self) { action in
                                entry(action.title, symbol: action.symbol, selected: current == action) { select(action) }
                            }
                        }
                    }
                }
            }
            .listStyle(.inset)
        }
        .frame(width: 470, height: 485)
    }

    private var groups: [(String, [Action])] {
        Action.groups + [(L("Organizar janelas", "Arrange windows"), WindowLayoutAction.allCases.map(Action.window))]
    }

    private var customMatches: Bool {
        [L("Personalizado", "Custom"), L("Gravar tecla ou atalho…", "Record a key or shortcut…"),
         L("Abrir aplicativo…", "Open app…"), L("Abrir site…", "Open website…"),
         L("Inserir texto…", "Insert text…")].contains(where: matches)
    }

    private var hasResults: Bool {
        matches(defaultTitle) || customMatches || groups.contains { group in
            matches(group.0) || group.1.contains { matches($0.title) }
        }
    }

    private func matches(_ title: String) -> Bool {
        let search = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return search.isEmpty || title.range(of: search, options: [.caseInsensitive, .diacriticInsensitive]) != nil
    }

    @ViewBuilder private func option(_ title: String, _ symbol: String, action: @escaping () -> Void) -> some View {
        if matches(title) || matches(L("Personalizado", "Custom")) {
            entry(title, symbol: symbol, selected: false, action: action)
        }
    }

    private func entry(_ title: String, symbol: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol).frame(width: 20).foregroundStyle(.secondary)
                Text(title)
                Spacer()
                if selected { Image(systemName: "checkmark").foregroundStyle(pulsoAccent) }
            }
            .frame(minHeight: 23)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var inputEditor: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(input == .url ? L("Abrir site", "Open website") : L("Inserir texto", "Insert text"))
                .font(.title3.weight(.semibold))
            if input == .url {
                TextField("https://example.com", text: $content)
                    .textFieldStyle(.roundedBorder)
                    .accessibilityLabel(L("Endereço do site", "Website address"))
            } else {
                TextEditor(text: $content).frame(height: 95)
                    .border(Color.secondary.opacity(0.3))
                    .accessibilityLabel(L("Texto para inserir", "Text to insert"))
                Text(L("O texto fica salvo neste Mac.", "Text is stored on this Mac."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Spacer()
                Button(L("Voltar", "Back")) { input = nil }
                    .keyboardShortcut(.cancelAction)
                Button(L("Salvar", "Save")) {
                    if let editingAction { select(editingAction) }
                }
                .keyboardShortcut(.defaultAction)
                .disabled(editingAction == nil)
            }
        }
        .padding(18)
        .frame(width: 410)
    }

    private var editingAction: Action? {
        (input == .url ? Action.openURL(content) : .insertText(content)).sanitized()
    }

    private func open(_ editor: Input) {
        content = ""
        if case .openURL(let value) = current, editor == .url { content = value }
        if case .insertText(let value) = current, editor == .text { content = value }
        input = editor
    }

    private func pickApp() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.application]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.prompt = L("Escolher", "Choose")
        if panel.runModal() == .OK, let url = panel.url {
            select(.openApp(path: url.path))
        }
    }
}
