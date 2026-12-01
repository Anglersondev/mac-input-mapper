# Releases and stable publication gate

## Current release

**[Mac Input Mapper 1.0](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0)** includes permanent access to permissions, a clickable visual keyboard, equivalent-DPI controls, verified pointer feedback and macOS-reported Bluetooth battery percentages. A Universal ZIP and SHA-256 checksum accompany the release. The package uses ad-hoc signing and has not been notarized.

The workflow runs XCTest, Universal compilation and packaging on both architectures. [View current CI results](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46704078312).

The maintainer approved publishing Mac Input Mapper 1.0.0 as the latest release before completing the checks below. The package uses ad-hoc signing and has not been notarized. The historical Mouse Mapper Mac commit is tagged `mouse-mapper-mac-v1.0.0`.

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

A versão [1.0](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0) reúne acesso permanente às permissões, teclado visual clicável, DPI equivalente, confirmação do ponteiro e bateria Bluetooth quando informada pelo macOS. O pacote Universal usa assinatura ad hoc. A notarização e a validação física completa permanecem pendentes. A autorização e a instalação desta atualização ficam a cargo do usuário.

A matriz acima registra os testes de hardware, retomada de sessão, consumo e distribuição que ainda precisam ser concluídos.
