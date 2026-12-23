import AppKit
import MacInputMapperShared
import SwiftUI

struct AboutPage: View {
    private let website = URL(string: "https://anglerson.com.br/")!
    private let github = URL(string: "https://github.com/Anglersondev/mac-input-mapper")!
    private var issues: URL { github.appendingPathComponent("issues") }
    private let donation = URL(string: "https://pixgg.com/Anglerson")!

    private var version: String {
        let value = Bundle.main.object(forInfoDictionaryKey: "MacInputMapperReleaseLabel") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
            ?? "dev"
        // 1.1.0 aparece como 1.1.
        return value.filter { $0 == "." }.count == 2 && value.hasSuffix(".0") ? String(value.dropLast(2)) : value
    }

    var body: some View {
        PageHeader(title: L("Sobre", "About"))
        Card {
            HStack(spacing: 13) {
                Image(nsImage: NSApp.applicationIconImage)
                    .resizable()
                    .frame(width: 55, height: 55)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Mac Input Mapper").font(.title2.weight(.semibold))
                    Text(L("Um app. Controle total.", "One app. Full control."))
                        .font(.callout).foregroundStyle(.secondary)
                }
                Spacer(minLength: 12)
                Text(L("Versão \(version)", "Version \(version)"))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        Card {
            SettingRow(title: L("Desenvolvido por Anglerson", "Developed by Anglerson"), symbol: "person.crop.circle") {
                EmptyView()
            }
            Divider()
            SettingRow(title: L("Site oficial", "Official website"), symbol: "globe") {
                externalLink("anglerson.com.br", to: website)
            }
            Divider()
            SettingRow(title: L("Repositório no GitHub", "GitHub repository"), symbol: "chevron.left.forwardslash.chevron.right") {
                externalLink("GitHub", to: github)
            }
            Divider()
            SettingRow(title: L("Relatar um problema", "Report an issue"), symbol: "exclamationmark.bubble") {
                externalLink(L("Abrir issues", "Open issues"), to: issues)
            }
            if let license = Bundle.main.url(forResource: "LICENSE", withExtension: "txt") {
                Divider()
                SettingRow(title: L("Licença de código aberto", "Open-source license"), symbol: "doc.text") {
                    Button("MIT") { NSWorkspace.shared.open(license) }.buttonStyle(.link)
                }
            }
        }
        Card {
            SettingRow(title: L("Apoie o desenvolvimento", "Support development"),
                       detail: L("Doação voluntária via Pix.", "Optional donation via Pix."),
                       symbol: "heart") {
                Link(destination: donation) {
                    Label(L("Doar via Pix", "Donate via Pix"), systemImage: "arrow.up.right")
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func externalLink(_ title: String, to url: URL) -> some View {
        Link(destination: url) {
            HStack(spacing: 5) {
                Text(title)
                Image(systemName: "arrow.up.right").font(.caption2)
            }
        }
    }
}
