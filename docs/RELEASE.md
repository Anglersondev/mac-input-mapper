# Releases and validation

## Current release

**[Mac Input Mapper 1.0](https://github.com/Anglersondev/mac-input-mapper/releases/latest)** (build 16) fixes scroll direction and speed with smooth scrolling off and slower double-clicks. It also includes page zoom with a key + mouse wheel in web browsers, reapplies the saved pointer speed when a mouse reconnects, detects special keyboard keys and supports global mappings, with a permissions setup that opens the correct macOS panels and can clear outdated Helper permission records. A Universal ZIP and SHA-256 checksum accompany the release. The package uses ad-hoc signing and has not been notarized.

The workflow runs XCTest, Universal compilation and packaging on both architectures. [View macOS CI runs](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml).

Build 12 passed 80 local keyboard and permission checks. The Universal app and Helper signatures were verified, and both permission buttons were exercised on macOS 27.3. Physical key coverage and complete runtime validation are tracked below.

## Stable release preparation

Mac Input Mapper provides mouse button and keyboard key remapping, custom keyboard shortcuts, mouse gestures, per-app profiles, smooth scrolling, pointer speed and acceleration controls, and a native interface in English and Brazilian Portuguese.

- Minimum OS: macOS 13 Ventura.
- Architectures: Apple silicon and Intel in one bundle. A universal binary does not replace runtime verification on each platform.
- Install: unzip **MacInputMapper-1.0.0.zip**, move the app into Applications, open it, and grant only the permissions documented in the README.
- The published release includes a SHA-256 checksum and download link. Developer ID signing and notarization remain pending.

## macOS validation matrix

Record the OS, hardware, connection, permissions and result for each gate.

| Gate | Evidence required |
| --- | --- |
| Real input | USB and Bluetooth mouse buttons, ANSI/ISO/ABNT2 physical keyboards, capture twice in another app |
| Recovery | Hold remapped key, disconnect keyboard, suspend/resume, exercise emergency chord in mouse-only mode |
| Pointer | Confirm saved speed and acceleration immediately after logout/login with the window closed, then reconnect Bluetooth |
| Platforms | Physical Apple silicon and Intel runs, plus a macOS 13 smoke test |
| App UX | English and Brazilian Portuguese, light and dark, VoiceOver, keyboard navigation |
| Performance | Instruments Time Profiler, Allocations/Leaks and Energy Log, controlled comparison of idle and active input latency |
| Distribution | Developer ID, notarization and stapling, downloaded ZIP signature and Gatekeeper, CI in both runners |
| Publication | Verify repository and release URLs, Pages deployment, canonical/hreflang and Search Console availability |

## Signing

Set `SIGN_IDENTITY` to a valid Developer ID Application identity. Build with `UNIVERSAL=1 ./scripts/build-app.sh`. Configure a local `notarytool` keychain profile outside the repository, then use `NOTARY_PROFILE=<profile> ./scripts/package.sh <version>`. The build signs nested code before the app and the packaging step verifies an extracted copy. The notarization credential stays in the keychain.

## Português (Brasil)

A versão [1.0](https://github.com/Anglersondev/mac-input-mapper/releases/latest) (compilação 16) corrige a direção e a velocidade da rolagem com a rolagem suave desligada e o clique duplo mais lento. Ela também inclui o zoom de página com tecla + rodinha nos navegadores, reaplica a velocidade do ponteiro quando o mouse reconecta, detecta teclas especiais, aplica regras globais e abre os painéis de permissões corretos para o Helper no macOS. O pacote Universal usa assinatura ad hoc. A notarização e a validação física completa permanecem pendentes. A autorização e a instalação desta atualização ficam a cargo do usuário.

A matriz acima registra os testes de hardware, retomada de sessão, consumo e distribuição que ainda precisam ser concluídos.
