// swift-tools-version:5.9
import PackageDescription

let release: [SwiftSetting] = [.unsafeFlags(["-Osize"], .when(configuration: .release))]

let package = Package(
    name: "MouseMapperMac",
    platforms: [.macOS(.v13)],
    targets: [
        // Modelo e comunicação, usados pelos dois processos.
        .target(name: "MouseMapperMacShared", path: "Sources/MouseMapperMacShared", swiftSettings: release),
        // Faz o trabalho: botões, rolagem, ponteiro. Sem SwiftUI, fica sempre rodando.
        .executableTarget(name: "MouseMapperMacHelper", dependencies: ["MouseMapperMacShared"],
                          path: "Sources/MouseMapperMacHelper", swiftSettings: release),
        // Janela de ajustes em SwiftUI. Só roda enquanto está aberta.
        .executableTarget(name: "MouseMapperMac", dependencies: ["MouseMapperMacShared"],
                          path: "Sources/MouseMapperMac", swiftSettings: release),
        // Testes da lógica que não depende de hardware: `swift test`.
        .testTarget(name: "MouseMapperMacTests", dependencies: ["MouseMapperMacShared", "MouseMapperMacHelper"],
                    path: "Tests/MouseMapperMacTests"),
    ]
)
