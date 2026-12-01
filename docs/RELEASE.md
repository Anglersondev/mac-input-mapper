# Releases and stable publication gate

## Current pre-release

**[Mac Input Mapper 1.0.0-rc.1](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0-rc.1)** is available for evaluation, with a Universal ZIP and SHA-256 checksum. It uses ad-hoc signing and has not been notarized. Review macOS security prompts before installation.

The audited application code passed 147 XCTest tests on each of the Apple silicon and Intel runners, with Universal builds and packaging on both. [View the recorded CI run](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46672290721).

No stable tag is created while stability, device compatibility or distribution signing checks remain open. The old Mouse Mapper Mac release and its download were removed at the maintainer's request. Its historical Git tag `v1.0.0` still points to `3827497ac287d4b9efab3d2e608b7a089a20d595`. Resolve the tag conflict before publishing a Mac Input Mapper stable release.

## Stable release preparation

Mac Input Mapper provides mouse button and keyboard key remapping, custom keyboard shortcuts, mouse gestures, per-app profiles, smooth scrolling, pointer speed and acceleration controls, and a native interface in English and Brazilian Portuguese.

- Minimum OS: macOS 13 Ventura.
- Architectures: Apple silicon and Intel in one bundle. A universal binary does not replace runtime verification on each platform.
- Install: unzip **MacInputMapper-1.0.0.zip**, move the app into Applications, open it, and grant only the permissions documented in the README.
- The stable release will list Developer ID verification, notarization, the SHA-256 checksum, and a permanent download link after publication.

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

A candidata [1.0.0-rc.1](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0-rc.1) está disponível como pré-lançamento para avaliação, com ZIP Universal e checksum SHA-256. Ela usa assinatura ad hoc e ainda não foi notarizada. A release antiga do Mouse Mapper Mac foi removida a pedido do desenvolvedor, com sua tag histórica preservada.

O lançamento estável exige testes de hardware, retomada de sessão, consumo, assinatura Developer ID e notarização. Execute a matriz acima antes de criar a tag ou distribuir o ZIP estável.
