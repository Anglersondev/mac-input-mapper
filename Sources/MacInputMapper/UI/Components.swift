import AppKit
import MacInputMapperShared
import SwiftUI

// Seleciona o property wrapper, disponível também nas Command Line Tools sem a macro do Xcode 27.
typealias ViewState<Value> = State<Value>

struct Card<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) { content }
            .padding(17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(pulsoPanel))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(pulsoLine))
    }
}

struct PageHeader: View {
    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 30, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(.callout).foregroundStyle(.secondary)
            }
        }
        .padding(.bottom, 6)
    }
}

struct MappingSection: View {
    let count: Int

    var body: some View {
        HStack {
            Text(L("Mapeamentos", "Mappings"))
                .font(.system(size: 13, weight: .semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Text(count == 1 ? L("1 entrada", "1 input") : L("\(count) entradas", "\(count) inputs"))
                .font(.system(size: 12, weight: .medium).monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel(count == 1 ? L("1 mapeamento", "1 mapping") : L("\(count) mapeamentos", "\(count) mappings"))
        }
        .padding(.horizontal, 2)
        .padding(.top, 4)
    }
}

struct DeviceSummary: View {
    let devices: [DetectedDevice]
    let symbol: String
    @ViewState private var batteries: [String: Int] = [:]
    @ViewState private var refreshing = false

    var body: some View {
        if !devices.isEmpty {
            VStack(spacing: 8) {
                ForEach(devices, id: \.self) { device in
                    HStack(spacing: 8) {
                        Image(systemName: symbol).foregroundStyle(pulsoAccent).accessibilityHidden(true)
                        Text(device.name).lineLimit(1).fontWeight(.medium)
                        Spacer(minLength: 8)
                        if device.transport.localizedCaseInsensitiveContains("bluetooth") {
                            if let percent = batteries[device.name] {
                                Label("\(percent)%", systemImage: percent <= 20 ? "battery.25percent" : "battery.100percent")
                                    .monospacedDigit()
                                    .foregroundStyle(percent <= 20 ? Color.orange : Color.secondary)
                                    .accessibilityLabel(L("Bateria de \(device.name): \(percent)%", "\(device.name) battery: \(percent)%"))
                            } else {
                                Text(L("Bateria indisponível", "Battery unavailable")).foregroundStyle(.secondary)
                            }
                            Button(L("Atualizar", "Refresh")) {
                                Task { await updateBattery(refresh: true) }
                            }
                            .buttonStyle(.link).disabled(refreshing)
                        } else {
                            Text(device.transport).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .font(.callout)
            .padding(.horizontal, 12).padding(.vertical, 10)
            .background(pulsoPanel, in: RoundedRectangle(cornerRadius: 6))
            .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(pulsoLine))
            .task(id: devices) { await updateBattery() }
        }
    }

    @MainActor private func updateBattery(refresh: Bool = false) async {
        guard devices.contains(where: { $0.transport.localizedCaseInsensitiveContains("bluetooth") }) else { return }
        refreshing = true
        batteries = await DeviceBatteryReader.shared.read(refresh: refresh)
        refreshing = false
    }
}

struct SettingRow<Trailing: View>: View {
    let title: String
    var detail: String?
    var symbol: String?
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            if let symbol {
                Image(systemName: symbol)
                    .frame(width: 22)
                    .foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                if let detail {
                    Text(detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
    }
}

struct LoginItemSetting: View {
    @EnvironmentObject private var core: HelperLink
    @ViewState private var loginError: String?

    private var detail: String {
        switch core.loginItemStatus {
        case .enabled:
            return L("Ativo. O Helper inicia em segundo plano.", "On. The helper starts in the background.")
        case .requiresApproval:
            return L("Aguardando aprovação do macOS.", "Waiting for macOS approval.")
        case .notFound:
            return L("O macOS não encontrou o Helper deste app.", "macOS could not find this app’s helper.")
        default:
            return L("Inicia o Helper no login com a janela fechada.", "Starts the helper at login with the window closed.")
        }
    }

    var body: some View {
        let title = L("Abrir ao ligar o Mac", "Open at login")
        Card {
            SettingRow(title: title, detail: detail, symbol: "sunrise") {
                Toggle(title, isOn: Binding(get: { core.launchAtLoginRequested }, set: setLaunchAtLogin))
                    .toggleStyle(.switch)
                    .labelsHidden()
            }
            if core.loginItemStatus == .requiresApproval {
                Button(L("Abrir Itens de Início", "Open Login Items"), action: core.openLoginItemsSettings)
                    .buttonStyle(.link)
            }
            if let loginError = loginError ?? core.loginItemUpdateError {
                Label(loginError, systemImage: "exclamationmark.circle")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func setLaunchAtLogin(_ on: Bool) {
        do {
            try core.setLaunchAtLogin(on)
            loginError = nil
        } catch {
            loginError = L("Não foi possível alterar o início automático. \(error.localizedDescription)",
                           "Could not change the login item. \(error.localizedDescription)")
        }
    }
}

struct PermissionBanner: View {
    @EnvironmentObject var core: HelperLink
    var body: some View {
        Card {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                VStack(alignment: .leading, spacing: 4) {
                    Text(L("Permissões do mouse e teclado", "Mouse and keyboard permissions")).font(.headline)
                    Text(L("Autorize o Mac Input Mapper Helper desta versão nos Ajustes do Sistema.",
                           "Allow the Mac Input Mapper Helper from this version in System Settings."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            row(.remapping, detail: L("Permite remapear teclas e botões.", "Lets the helper remap keys and buttons."))
            row(.inputMonitoring, detail: L("Permite detectar sinais especiais do teclado e do mouse.",
                                             "Lets the helper detect special keyboard and mouse signals."))
            HStack {
                Button(L("Mostrar Helper", "Show Helper"), action: core.revealHelper)
                    .disabled(!core.hasEmbeddedHelper)
                Button(L("Copiar caminho", "Copy path"), action: core.copyHelperPath)
                    .disabled(!core.hasEmbeddedHelper)
                Button(L("Reiniciar Helper", "Restart Helper"), action: core.restartHelper)
                    .disabled(core.preparingPermission || core.restarting)
            }
            Text(L("Em Autorizar Helper, o app tenta limpar o registro anterior desse acesso e abre o painel correto. Nos Ajustes, use Adicionar (+) e confirme com Touch ID ou senha se o macOS pedir. No seletor de arquivos, use ⇧⌘G para colar o caminho do Helper.",
                   "Allow helper attempts to clear its previous decision for that access and opens the right pane. In Settings, choose Add (+) and confirm with Touch ID or your password if prompted. In the file picker, press ⇧⌘G to paste the helper’s path."))
                .font(.callout).foregroundStyle(.secondary)
            if PermissionSettings.remappingPanel == .protectionOverride {
                Text(L("Ao limitar o controle a aplicativos específicos, o macOS pode restringir o remapeamento global.",
                       "Limiting control to specific applications can restrict global remapping."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let problem = core.permissionProblem {
                Text(problem).font(.callout).foregroundStyle(.secondary)
            }
            if let error = core.status.hidError {
                Text(L("O macOS autorizou a entrada, mas o leitor HID falhou (\(error)).", "macOS allowed input, but the HID reader failed (\(error))."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func row(_ pane: PermissionSettings.Pane, detail: String) -> some View {
        let granted = core.connected && pane.isAuthorized(core.status)
        let ready = core.connected && pane.isReady(core.status)
        let button = granted || ready ? L("Abrir Ajustes", "Open Settings") : L("Autorizar Helper", "Allow helper")
        return SettingRow(title: pane.title, detail: detail, symbol: ready ? "checkmark.circle.fill" : "circle") {
            if ready {
                Text(L("Ativo", "Active")).foregroundStyle(.green)
            } else if granted {
                Text(L("Autorizado, aguardando acesso", "Allowed, waiting for access"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(button) { core.openPermissionSettings(pane) }
                .buttonStyle(.bordered)
                .accessibilityLabel("\(button) · \(pane.title)")
                .disabled(core.preparingPermission)
        }
    }
}
