# Releases and stable publication gate

## Current release

**[Mac Input Mapper 1.0, build 9](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0)** is available with a Universal ZIP and SHA-256 checksum. It includes equivalent-DPI controls and pointer reapplication. The package uses ad-hoc signing and has not been notarized. Review macOS security prompts before installation.

Intel CI ran 154 XCTest tests with zero failures, followed by Universal compilation and packaging. The local Apple silicon assertions adapter ran 154 checks with zero failures. Apple silicon CI was queued at publication. [View current CI results](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46695711620).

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

A versão [1.0, build 9](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0) está publicada com DPI equivalente, reaplicação do ponteiro, ZIP Universal e checksum SHA-256. Usa assinatura ad hoc. A notarização e a validação física completa permanecem pendentes. As releases anteriores foram removidas a pedido do desenvolvedor.

A matriz acima registra os testes de hardware, retomada de sessão, consumo e distribuição que ainda precisam ser concluídos.
