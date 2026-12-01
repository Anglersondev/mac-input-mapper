# Initial Stable Release — publication gate

The packaged release candidate is for local evaluation. No stable tag is created while stability, device compatibility or distribution signing checks remain open. The existing repository already has a Mouse Mapper Mac tag named `v1.0.0` at `3827497ac287d4b9efab3d2e608b7a089a20d595`. Resolve the conflict before publishing a Mac Input Mapper stable release.

## Draft release notes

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

A candidata serve para avaliação local. O lançamento estável exige testes de hardware, retomada de sessão, consumo, assinatura Developer ID e notarização. Execute a matriz acima antes de criar a tag pública ou distribuir o ZIP estável.
