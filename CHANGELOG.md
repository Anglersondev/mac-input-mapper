# Changelog

## 1.0.0-rc.1 — Release candidate

- Rename the application and helper to Mac Input Mapper. Keep established bundle identifiers and the Pulso configuration directory to preserve settings.
- Replace distributed application messages with signed-peer local IPC and serialize configuration transactions.
- Track shared synthetic key outputs and clean up held state on tap interruption, keyboard removal, sleep and helper shutdown.
- Register the emergency chord separately from the ordinary keyboard tap and skip keyboard interception for standard mouse-only settings when the registration succeeds.
- Use the public IOKit service interfaces for per-device pointer settings. Restrict the legacy fallback and remove private Dock calls.
- Keep English and Brazilian Portuguese, the native settings interface and the separate background helper.

Stable release is pending the checks in [the release notes](docs/RELEASE.md).

## 1.0.0-rc.1 — Português (Brasil)

Nova identidade Mac Input Mapper, comunicação local autenticada, gravação de preferências com controle de concorrência, recuperação de teclas sintéticas, atalho de emergência independente e uso prioritário de APIs públicas para o ponteiro. A versão estável depende dos testes de lançamento.
