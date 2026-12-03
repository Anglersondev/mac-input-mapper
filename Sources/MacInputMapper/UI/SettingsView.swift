import AppKit
import MacInputMapperShared
import SwiftUI

private func appearanceColor(light: UInt32, dark: UInt32) -> Color {
    Color(nsColor: NSColor(name: nil) { appearance in
        let hex = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        return NSColor(srgbRed: Double((hex >> 16) & 0xFF) / 255,
                       green: Double((hex >> 8) & 0xFF) / 255,
                       blue: Double(hex & 0xFF) / 255, alpha: 1)
    })
}

let pulsoAccent = appearanceColor(light: 0x175BD9, dark: 0x8CB4FF)
let pulsoCanvas = appearanceColor(light: 0xF6F7F9, dark: 0x181C23)
let pulsoPanel = appearanceColor(light: 0xFFFFFF, dark: 0x222732)
let pulsoLine = appearanceColor(light: 0xE2E6EC, dark: 0x353D49)
let pulsoSelection = appearanceColor(light: 0xEDF1F6, dark: 0x303C50)

struct SettingsView: View {
    @EnvironmentObject var core: HelperLink
    @EnvironmentObject var store: ConfigStore
    @ViewState private var page: Page = .keyboard
    @ViewState private var showPermissions = false

    enum Page: String, CaseIterable, Identifiable {
        case keyboard, mouse, pointer, scroll, apps, diagnostics, general, about
        var id: String { rawValue }

        var title: String {
            switch self {
            case .keyboard: return L("Teclado", "Keyboard")
            case .mouse: return L("Mouse", "Mouse")
            case .pointer: return L("Ponteiro", "Pointer")
            case .scroll: return L("Rolagem", "Scrolling")
            case .apps: return L("Perfis por app", "App profiles")
            case .diagnostics: return L("Diagnóstico", "Diagnostics")
            case .general: return L("Geral", "General")
            case .about: return L("Sobre", "About")
            }
        }

        var symbol: String {
            switch self {
            case .keyboard: return "keyboard"
            case .mouse: return "computermouse"
            case .pointer: return "cursorarrow"
            case .scroll: return "arrow.up.arrow.down"
            case .apps: return "square.stack"
            case .diagnostics: return "waveform.path"
            case .general: return "gearshape"
            case .about: return "info.circle"
            }
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar
            Divider()
            VStack(spacing: 0) {
                permissionsBar
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 16) {
                        serviceNotice
                        switch page {
                        case .keyboard: KeyboardPage()
                        case .mouse: ButtonsPage()
                        case .pointer: PointerPage()
                        case .scroll: ScrollPage()
                        case .apps: AppsPage()
                        case .diagnostics: DiagnosticsPage()
                        case .general: GeneralPage()
                        case .about: AboutPage()
                        }
                    }
                    .padding(.vertical, 28)
                    .padding(.horizontal, 30)
                    .frame(maxWidth: 820, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                .id(page)
            }
            .background(pulsoCanvas)
        }
        .tint(pulsoAccent)
        .frame(minWidth: 840, minHeight: 600)
    }

    private var permissionsBar: some View {
        HStack(spacing: 9) {
            Image(systemName: "lock.shield").foregroundStyle(pulsoAccent)
            Text(!core.connected ? L("Conectando ao Helper…", "Connecting to helper…")
                 : (!core.status.running ? L("Autorize o Helper para usar os mapeamentos", "Allow the helper to use mappings")
                    : (!PermissionSettings.Pane.inputMonitoring.isReady(core.status)
                       ? L("Confira o acesso às teclas e aos botões especiais", "Review access for special keys and buttons")
                       : L("Permissões de mouse e teclado", "Mouse and keyboard permissions"))))
                .font(.callout)
            Spacer()
            Button(L("Permissões", "Permissions")) { showPermissions = true }
                .sheet(isPresented: $showPermissions) {
                    VStack(alignment: .trailing, spacing: 16) {
                        PermissionBanner()
                        Button(L("Concluído", "Done")) { showPermissions = false }
                            .keyboardShortcut(.defaultAction)
                    }
                    .padding(24).frame(width: 550).tint(pulsoAccent)
                }
        }
        .padding(.horizontal, 30)
        .frame(minHeight: 40)
        .background(pulsoSelection.opacity(0.55))
        .overlay(alignment: .bottom) { Rectangle().fill(pulsoLine).frame(height: 1) }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 19) {
            HStack(spacing: 9) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 38, height: 38)
                    .accessibilityHidden(true)
                Text("Mac Input Mapper")
                    .font(.system(size: 15, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.8)
            }
            .padding(.leading, 7)
            .padding(.top, 17)

            navigation(L("DISPOSITIVOS", "DEVICES"), [.keyboard, .mouse, .pointer, .scroll])
            navigation(L("AJUSTES", "SETTINGS"), [.apps, .diagnostics, .general, .about])
            Spacer()

            Divider()
            HStack(spacing: 8) {
                Circle()
                    .fill(store.config.enabled && core.running ? pulsoAccent : Color.secondary.opacity(0.45))
                    .frame(width: 7, height: 7)
                Text(store.config.enabled
                     ? (core.running ? L("Em execução", "Running") : L("Aguardando acesso", "Waiting for access"))
                     : L("Pausado", "Paused"))
                    .font(.system(size: 11, weight: .medium))
                Spacer(minLength: 0)
                Button {
                    store.config.enabled.toggle()
                } label: {
                    Image(systemName: store.config.enabled ? "pause.fill" : "play.fill")
                        .frame(width: 20, height: 20)
                }
                .buttonStyle(.borderless)
                .help(store.config.enabled ? L("Pausar Mac Input Mapper", "Pause Mac Input Mapper") : L("Ativar Mac Input Mapper", "Enable Mac Input Mapper"))
                .accessibilityLabel(store.config.enabled ? L("Pausar Mac Input Mapper", "Pause Mac Input Mapper") : L("Ativar Mac Input Mapper", "Enable Mac Input Mapper"))
            }
            .padding(.horizontal, 7)
        }
        .padding(.horizontal, 13)
        .padding(.bottom, 12)
        .frame(width: 194)
        .background(pulsoPanel)
    }

    private func navigation(_ title: String, _ pages: [Page]) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 9, weight: .semibold))
                .tracking(0.7)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 8)
                .padding(.bottom, 4)
            ForEach(pages) { item in
                Button {
                    if item != page {
                        core.cancelLearning()
                        page = item
                    }
                } label: {
                    Label {
                        Text(item.title)
                            .font(.system(size: 13, weight: page == item ? .semibold : .regular))
                    } icon: {
                        Image(systemName: item.symbol)
                            .foregroundStyle(page == item ? pulsoAccent : Color.secondary)
                            .frame(width: 19)
                    }
                    .foregroundStyle(page == item ? pulsoAccent : Color.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .frame(height: 32)
                    .background(page == item ? pulsoSelection : Color.clear, in: RoundedRectangle(cornerRadius: 6))
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(page == item ? .isSelected : [])
            }
        }
    }

    @ViewBuilder private var serviceNotice: some View {
        if core.restarting {
            ProgressView(L("Reiniciando o processo em segundo plano…", "Restarting the background process…"))
                .controlSize(.small)
        } else if core.helperStopped || core.helperError {
            Card {
                SettingRow(title: L("Processo em segundo plano parado", "Background process stopped"), symbol: "pause.circle") {
                    Button(L("Iniciar", "Start"), action: core.restartHelper)
                }
            }
        }
        if store.saveFailed {
            Label(L("Não foi possível salvar os ajustes.", "Settings could not be saved."),
                  systemImage: "exclamationmark.triangle")
                .font(.callout).foregroundStyle(.orange)
        }
    }
}
