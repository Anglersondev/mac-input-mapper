import Foundation

/// Wire vocabulary shared by the two authenticated socket endpoints.
public enum IPC {
    // Os IDs vinculam as preferências do macOS, os itens de início e os nomes das notificações.
    public static let appBundleID = "com.anglersondev.pulso"
    public static let helperBundleID = "com.anglersondev.pulso.helper"

    public enum Message: String, Codable {
        /// O config.json mudou; quem não salvou relê.
        case configChanged
        /// Ajustes → Helper. userInfo["cmd"]: um `Command`.
        case command
        /// Helper → Ajustes. userInfo: chaves de `Status`.
        case status
        /// Helper → Ajustes. userInfo["trigger"]: JSON do botão detectado.
        case learned
        /// Helper → Ajustes. userInfo["lines"]: linhas novas do diagnóstico.
        case log
    }

    public enum Command: String {
        case status, learnStart, learnKeyboard, learnStop, diagnosticsOn, diagnosticsOff
        case requestRemapping = "requestAccessibility"
        case requestInputMonitoring, reapplyPointer, quit
    }

    /// Estado do Helper, enviado em resposta a `Command.status` e quando algo muda.
    public struct Status: Equatable {
        /// Autorização para modificar eventos. A chave legada do protocolo é `ax`.
        public var accessibility = false
        public var windowAccess = false
        public var inputMonitoring = false
        public var hidReady = false
        public var specialKeysReady = false
        public var hidError: Int32?
        public var helperBuild = ""
        public var running = false
        public var learning = false
        public var memoryMB = 0.0
        public var devices: [String] = []
        /// Resultado da última aplicação de velocidade/aceleração.
        public var pointerReport = ""
        public var pointerAppliedMultiplier: Double?

        public init() {}

        public init?(_ info: [AnyHashable: Any]) {
            guard let running = info["running"] as? Bool else { return nil }
            self.running = running
            accessibility = info["ax"] as? Bool ?? false
            windowAccess = info["windowAccess"] as? Bool ?? false
            inputMonitoring = info["im"] as? Bool ?? false
            hidReady = info["hidReady"] as? Bool ?? inputMonitoring
            specialKeysReady = info["specialKeysReady"] as? Bool ?? false
            hidError = info["hidError"] as? Int32
            helperBuild = info["build"] as? String ?? ""
            learning = info["learning"] as? Bool ?? false
            memoryMB = info["memory"] as? Double ?? 0
            devices = info["devices"] as? [String] ?? []
            pointerReport = info["pointer"] as? String ?? ""
            if let multiplier = info["pointerMultiplier"] as? Double,
               multiplier.isFinite, (0.25 ... 4).contains(multiplier) {
                pointerAppliedMultiplier = multiplier
            }
        }

        public var userInfo: [String: Any] {
            var info: [String: Any] = ["running": running, "ax": accessibility, "windowAccess": windowAccess, "im": inputMonitoring,
                 "hidReady": hidReady, "specialKeysReady": specialKeysReady, "build": helperBuild, "learning": learning,
                 "memory": memoryMB, "devices": devices, "pointer": pointerReport]
            if let hidError { info["hidError"] = hidError }
            if let pointerAppliedMultiplier { info["pointerMultiplier"] = pointerAppliedMultiplier }
            return info
        }
    }

    // MARK: Onde fica cada app

    /// O Helper mora dentro do app de ajustes: Mac Input Mapper.app/Contents/Library/LoginItems/.
    public static func helperURL(fromApp app: URL) -> URL {
        app.appendingPathComponent("Contents/Library/LoginItems/Mac Input Mapper Helper.app")
    }

    public static func appURL(fromHelper helper: URL) -> URL {
        helper.deletingLastPathComponent() // LoginItems
            .deletingLastPathComponent() // Library
            .deletingLastPathComponent() // Contents
            .deletingLastPathComponent() // Mac Input Mapper.app
    }
}
