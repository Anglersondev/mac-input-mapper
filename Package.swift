// swift-tools-version:5.9
import PackageDescription

let release: [SwiftSetting] = [.unsafeFlags(["-Osize"], .when(configuration: .release))]

let package = Package(
    name: "MacInputMapper",
    platforms: [.macOS(.v13)],
    targets: [
        // Modelo e comunicação, usados pelos dois processos.
        .target(name: "MacInputMapperShared", path: "Sources/MacInputMapperShared", swiftSettings: release),
        // Faz o trabalho: botões, rolagem, ponteiro. Sem SwiftUI, fica sempre rodando.
        .executableTarget(name: "MacInputMapperHelper", dependencies: ["MacInputMapperShared"],
                          path: "Sources/MacInputMapperHelper", swiftSettings: release),
        // Janela de ajustes em SwiftUI. Só roda enquanto está aberta.
        .executableTarget(name: "MacInputMapper", dependencies: ["MacInputMapperShared"],
                          path: "Sources/MacInputMapper", swiftSettings: release),
        // Testes da lógica que não depende de hardware: `swift test`.
        .testTarget(name: "MacInputMapperTests", dependencies: ["MacInputMapperShared", "MacInputMapperHelper"],
                    path: "Tests/MacInputMapperTests"),
    ]
)
