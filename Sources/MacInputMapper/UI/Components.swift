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
    @State private var batteries: [String: Int] = [:]
    @State private var refreshing = false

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
                    Text(L("Autorize “Mac Input Mapper Helper” nos Ajustes do Sistema. Você pode revisar os dois acessos aqui a qualquer momento.", "Allow “Mac Input Mapper Helper” in System Settings. You can review both permissions here at any time."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            Divider()
            if PermissionSettings.usesDeviceControlPanel {
                row(L("Controle do Dispositivo e Acesso a Dados", "Device Control and Data Access"),
                    L("Autorize o Helper neste painel para interceptar os cliques e ler os sinais do mouse.",
                      "Allow the helper in this pane to intercept clicks and read mouse signals."),
                    granted: core.status.accessibility && core.status.inputMonitoring,
                    ready: core.status.running && core.status.hidReady, command: .openDeviceControl)
            } else {
                row(L("Acessibilidade", "Accessibility"), L("Para interceptar cliques e executar ações.", "To intercept clicks and run actions."),
                    granted: core.status.accessibility, ready: core.status.running, command: .requestAccessibility)
                row(L("Monitoração de Entrada", "Input Monitoring"), L("Para ler mouses que mandam o botão lateral como tecla.", "To read mice that send side buttons as keys."),
                    granted: core.status.inputMonitoring, ready: core.status.hidReady, command: .requestInputMonitoring)
            }
            HStack {
                Button(L("Mostrar Helper", "Show Helper"), action: core.revealHelper)
                Button(L("Reiniciar Helper", "Restart Helper"), action: core.restartHelper)
            }
            Text(L("Se o Helper estiver ausente na Monitoração de Entrada, clique em Mostrar Helper e adicione o arquivo pelo botão + desse painel. O macOS também pode permitir a leitura pela Acessibilidade.",
                   "If the helper is missing from Input Monitoring, click Show Helper and add the file using the + button in that pane. macOS may also allow reading through Accessibility."))
                .font(.callout).foregroundStyle(.secondary)
            if let error = core.status.hidError {
                Text(L("O macOS autorizou a entrada, mas o leitor HID falhou (\(error)).", "macOS allowed input, but the HID reader failed (\(error))."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func row(_ title: String, _ detail: String, granted: Bool, ready: Bool, command: IPC.Command) -> some View {
        SettingRow(title: title, detail: detail, symbol: ready ? "checkmark.circle.fill" : "circle") {
            if ready {
                Text(L("Ativo", "Active")).foregroundStyle(.green)
            } else if granted {
                Text(L("Autorizado, aguardando acesso", "Allowed, waiting for access"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button(L("Abrir Ajustes", "Open Settings")) { core.openPermissionSettings(command) }
                .buttonStyle(.bordered)
        }
    }
}
