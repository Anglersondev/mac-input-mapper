# Contributing

Run `swift test` with full Xcode selected and `UNIVERSAL=1 ./scripts/build-app.sh` before sending a change. Hardware fixes should name the device, transport, layout, permissions and macOS version. Keep input paths bounded, preserve existing JSON compatibility and update both languages for user-facing changes. Include before-and-after evidence and keep test data free of personal information.

`bash scripts/check-special-keys.sh` runs keyboard regression checks using isolated settings and injected outputs, including on Command Line Tools hosts without XCTest. It does not read hardware or post actions and does not replace the full XCTest suite or physical-device validation.

## Português (Brasil)

Execute `swift test` com o Xcode completo selecionado e `UNIVERSAL=1 ./scripts/build-app.sh` antes de enviar alterações. Para mudanças de hardware, informe dispositivo, conexão, layout, permissões e versão do macOS. Preserve a leitura dos arquivos JSON existentes e atualize os dois idiomas. Inclua evidências antes e depois, sem dados pessoais.

`bash scripts/check-special-keys.sh` verifica a lógica do teclado com configurações isoladas e saídas injetadas, inclusive nas Command Line Tools sem XCTest. Não lê hardware nem envia ações e não substitui a suíte XCTest completa ou a validação física.
