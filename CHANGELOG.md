# Changelog

[Português (Brasil)](CHANGELOG.pt-BR.md)

## 1.0.0 (build 16) — Scroll direction and double-click fix

- With smooth scrolling off, reversed direction and scroll speed now apply once to every value in the wheel event. Pixel-based apps could keep the old direction, and 2× speed came out as 3× to 4×.
- A double-click counts when the second press arrives in time, even if the button is released later. Slower double-clicks ran two single clicks.

## 1.0.0 (build 15) — Page zoom setting fix

- The Page zoom switch and its options now stay on. Saving merged only the older scrolling fields into the file, so the new ones went back to their defaults on every save and the Helper never saw the feature enabled.

## 1.0.0 (build 14) — Page zoom with the mouse wheel

- In web browsers (Safari, Chrome, Edge, Firefox, Arc, Brave, Opera, Vivaldi, Zen), hold Control and turn the mouse wheel to zoom the page: up enlarges, down shrinks, with natural scrolling on or off.
- While a page is zoomed, reloading (⌘R), closing a tab, switching tabs or going back/forward first sends ⌘0, so the browser does not remember the zoom for that site. The keyboard is watched only while a page is zoomed.
- Scrolling settings add Page zoom, off by default, with the key (Control, Option or Command), a reverse-direction switch and the automatic reset.

## 1.0.0 (build 13) — Pointer reconnect fix

- Reapply the saved pointer speed when a mouse reconnects. The Helper kept one unscheduled HID event system client between applications, so its service list stayed on the old mouse and missed the reconnected one until settings changed. Each application now uses a fresh client.
- Keep retrying for 15 seconds after a mouse arrives, so a late macOS default on Bluetooth does not win. Each retry writes only when the driver reads back a different value.
- Add Reapply pointer speed to the menu bar menu while custom pointer speed is on.

## 1.0.0 (build 12) — Helper permissions

- Check PostEvent for remapping on macOS 27.3 and open the matching privacy pane from the settings app.
- Reveal and copy the current Helper’s path. When access is missing, Allow helper clears stale decisions for the corresponding services and Helper before authorization in System Settings.
- Keep existing authorizations and show separate readiness for remapping and Input Monitoring.

## 1.0.0 (build 11) — Special keyboard keys

- Add ten named action-key icons matching the Logitech Pebble K380s, with recording of the actual signal instead of assumed F-key codes.
- Read keyboard Consumer and vendor Consumer HID reports independently from mouse input, with global learning and per-app overrides.
- Detect keys without filtering by keyboard brand, show the actual source beside named icons, accept extended Quartz key codes and canonicalize standard media to avoid HID/Quartz duplicates.
- Persist action-key names, preserve existing rules and release held outputs on disconnect and pause.
- Complete the existing ViewState compatibility path for Command Line Tools with newer macOS SDKs.
- Add hardware-independent keyboard regression checks: `bash scripts/check-special-keys.sh`. Full XCTest still requires Xcode.

## 1.0 — Native interface and input controls

- Keep Permissions available after approval and during Helper restarts, in a persistent native sheet.
- Keep both permission settings links visible and explain macOS effective HID access.
- Add direct selection on the visual keyboard, mapped-key highlights and keycap styling.
- Show equivalent-DPI presets as buttons, separate hardware reference from target sensitivity, and flush target changes before reapplying.
- Display applied sensitivity only after verifying driver properties, including the global compatibility path.
- Add regression tests for verified pointer status and IPC validation.
- Show macOS-reported Bluetooth battery percentages with cached, on-demand UI queries.
- Remove decorative arrows from mapping rows and use compact native keycaps.

## 1.0.0 — Pointer sensitivity update

- Add equivalent-DPI presets and custom values based on an explicit mouse DPI reference.
- Keep the pointer speed scale synchronized with DPI selection and preserve older configurations.
- Show paused pointer controls clearly and add a manual reapply action.
- Verify the acceleration readback before reporting successful per-device application.
- Add regression checks for DPI conversion, invalid values, persistence and concurrent edits.

## 1.0.0-rc.1 — Release candidate

- Rename the application and helper to Mac Input Mapper. Keep established bundle identifiers and the Pulso configuration directory to preserve settings.
- Replace distributed application messages with signed-peer local IPC and serialize configuration transactions.
- Track shared synthetic key outputs and clean up held state on tap interruption, keyboard removal, sleep and helper shutdown.
- Register the emergency chord separately from the ordinary keyboard tap and skip keyboard interception for standard mouse-only settings when the registration succeeds.
- Use the public IOKit service interfaces for per-device pointer settings. Restrict the legacy fallback and remove private Dock calls.
- Keep English and Brazilian Portuguese, the native settings interface and the separate background helper.

Stable release is pending the checks in [the release notes](docs/RELEASE.md).
