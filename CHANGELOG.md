# Changelog

## 1.0.0 — Helper permissions (build 12)

- Check PostEvent for remapping on macOS 27.3 and open the matching privacy pane from the settings app.
- Reveal and copy the current Helper’s path. When access is missing, Allow helper clears stale decisions for the corresponding services and Helper before authorization in System Settings.
- Keep existing authorizations and show separate readiness for remapping and Input Monitoring.

## 1.0.0 — Permissões do Helper (compilação 12)

O botão Autorizar Helper abre o painel correto do macOS e mostra o Helper atual no Finder. O app tenta remover autorizações antigas do próprio Helper quando o acesso está pendente. No macOS 27.3, a checagem de remapeamento usa PostEvent e fica separada da Monitoração de Entrada.

## 1.0.0 — Special keyboard keys (build 11)

- Add ten named action-key icons matching the Logitech Pebble K380s, with recording of the actual signal instead of assumed F-key codes.
- Read keyboard Consumer and vendor Consumer HID reports independently from mouse input, with global learning and per-app overrides.
- Detect keys without filtering by keyboard brand, show the actual source beside named icons, accept extended Quartz key codes and canonicalize standard media to avoid HID/Quartz duplicates.
- Persist action-key names, preserve existing rules and release held outputs on disconnect and pause.
- Complete the existing ViewState compatibility path for Command Line Tools with newer macOS SDKs.
- Add hardware-independent keyboard regression checks: `bash scripts/check-special-keys.sh`. Full XCTest still requires Xcode.

## 1.0.0 — Teclas especiais do teclado (compilação 11)

Dez ícones de ação do Pebble K380s, gravação do sinal real, leitura HID Consumer e Consumer do fabricante, captura global e perfis por app. Nomes salvos com as regras, compatibilidade com configurações existentes e recuperação de teclas ao pausar ou desconectar. A versão permanece 1.0.0; Easy-Switch e sinais proprietários sem equivalente Quartz mantêm as limitações descritas nos READMEs.

## 1.0 — Native interface and input controls

- Keep Permissions available after approval and during Helper restarts, in a persistent native sheet.
- Keep both permission settings links visible and explain macOS effective HID access.
- Add direct selection on the visual keyboard, mapped-key highlights and keycap styling.
- Show equivalent-DPI presets as buttons, separate hardware reference from target sensitivity, and flush target changes before reapplying.
- Display applied sensitivity only after verifying driver properties, including the global compatibility path.
- Add regression tests for verified pointer status and IPC validation.
- Show macOS-reported Bluetooth battery percentages with cached, on-demand UI queries.
- Remove decorative arrows from mapping rows and use compact native keycaps.

## 1.0 — Interface nativa e controles de entrada

Permissões acessíveis após autorização, janela nativa com os dois acessos, teclado visual clicável, teclas mapeadas destacadas e controles de DPI mais claros. A confirmação de sensibilidade depende da leitura do driver. O valor de referência fica separado do valor que altera a velocidade.

Percentual de bateria Bluetooth quando informado pelo macOS, com cache e atualização sob demanda. Setas decorativas removidas dos mapeamentos.

## 1.0.0 — Pointer sensitivity update

- Add equivalent-DPI presets and custom values based on an explicit mouse DPI reference.
- Keep the pointer speed scale synchronized with DPI selection and preserve older configurations.
- Show paused pointer controls clearly and add a manual reapply action.
- Verify the acceleration readback before reporting successful per-device application.
- Add regression checks for DPI conversion, invalid values, persistence and concurrent edits.

## 1.0.0 — Atualização de sensibilidade

Predefinições e valor personalizado de DPI equivalente, referência informada pelo usuário, aviso de ponteiro pausado, reaplicação manual e confirmação da aceleração no driver. A escala de velocidade continua de 0,25× a 4×.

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
