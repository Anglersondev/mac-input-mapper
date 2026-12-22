<img src="Resources/AppIcon.png" alt="Mac Input Mapper app icon with keyboard and mouse symbols" width="88" height="88">

# Mac Input Mapper – Free Mouse Button & Keyboard Remapper for Mac

Remap mouse side buttons and special keyboard keys across macOS. Create global shortcuts, set per-app profiles, zoom web pages with Ctrl + scroll and tune smooth scrolling and pointer speed with a free, open-source native app for Apple silicon and Intel Macs.

[![macOS build and tests](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml/badge.svg)](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml) [![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![macOS 13 or later](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#system-requirements)

**[Download for macOS](https://github.com/Anglersondev/mac-input-mapper/releases/latest)** · [Website](https://anglersondev.github.io/mac-input-mapper/) · [English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Support development](https://pixgg.com/Anglerson)

**Current version — 1.0.0 (build 16).** This release uses ad-hoc signing and has not been notarized. Hardware validation, Developer ID signing and notarization are tracked in the [release checklist](docs/RELEASE.md).

![Native Mac Input Mapper mouse settings with button mappings and a connected Bluetooth mouse](docs/media/mouse.png)

## What is Mac Input Mapper?

Mac Input Mapper makes any mouse and keyboard feel made for your Mac. It is a free, open-source, native app that puts every mouse button, special key, scroll wheel and pointer setting in one settings window — no vendor software, no account, no telemetry.

- **Every button does something useful.** Side buttons go Back and Forward, the wheel click opens Mission Control, and a hold or drag can snap windows, take screenshots or run any shortcut.
- **Shortcuts that follow the app.** The same button can copy in your editor, close a tab in Safari and play/pause in Music.
- **Special keys, really remapped.** Camera, emoji, dictation and media keys on keyboards like the Logitech Pebble K380s are captured by their real signal and mapped globally.
- **Scrolling and zoom the way you want.** Smooth, reversible scrolling with adjustable speed, and Ctrl + scroll to zoom web pages that snap back to normal when you reload.
- **Precise pointer speed.** Set speed by equivalent DPI and turn mouse acceleration off for consistent aim.
- **Light and private.** A tiny native Helper runs in the background; everything stays on your Mac.

See the [user guide](docs/GUIDE.md) for mouse gestures, special keys, pointer speed and device compatibility.

## Features

| Feature | Available controls |
| --- | --- |
| Mouse button remapping | Assign extra buttons to shortcuts, system actions and navigation |
| Keyboard key remapping | Detect a physical key, special key or combination and assign a global or per-app action |
| Custom shortcuts | Configure keyboard combinations for supported mouse and keyboard inputs |
| Mouse gestures | Configure double-click, hold and drag actions for supported buttons |
| Smooth scrolling | Adjust wheel glide, scroll speed and scrolling direction |
| Page zoom with Ctrl + scroll | Hold Control, Option or Command and turn the wheel to zoom web pages in Safari, Chrome, Edge, Firefox, Arc and Brave |
| Mouse acceleration | Customize pointer speed and use linear tracking on supported drivers |
| Application profiles | Apply different mappings when a particular app is active |
| System and window actions | Screenshots, media, volume, desktop navigation and window layouts |
| Background operation | Start the Helper at login and choose whether to show its menu bar icon |
| Languages | English and Português (Brasil) |
| Device battery | macOS-reported Bluetooth battery percentages, cached and refreshed on demand |

## Download and install

1. Download **[MacInputMapper-1.0.0.dmg](https://github.com/Anglersondev/mac-input-mapper/releases/latest/download/MacInputMapper-1.0.0.dmg)** (or the [ZIP](https://github.com/Anglersondev/mac-input-mapper/releases/latest/download/MacInputMapper-1.0.0.zip)) from the [latest release](https://github.com/Anglersondev/mac-input-mapper/releases/latest).
2. Open the DMG, drag **Mac Input Mapper.app** into **Applications**, and open it.
3. In **Permissions**, use **Allow helper** next to the required access and authorize **Mac Input Mapper Helper** in System Settings.
4. Create a mapping in **Mouse** or **Keyboard**. A new configuration starts paused. Use the sidebar's play button to enable it.
5. Enable **General › Open at login** to start the Helper automatically. Approve it in macOS Login Items if prompted.

The release uses ad-hoc signing and has not been notarized. Review its release notes and the macOS security prompts before installation. A SHA-256 file is attached to the release. Put both downloaded files in the same directory and run the following command there to check the archive.

```sh
shasum -a 256 -c MacInputMapper-1.0.0.zip.sha256
```

## macOS permissions

| Permission | Purpose |
| --- | --- |
| Remapping | Lets the helper modify inputs and send shortcuts. The pane’s name depends on the macOS version. |
| Input Monitoring | Lets the helper read special keys and supported buttons that expose keyboard, media or HID signals. |
| Login Items | Starts the Helper at login when you enable automatic startup |

**Allow helper** opens the right pane in System Settings. The [user guide](docs/GUIDE.md#macos-permissions) covers macOS 27.3 and what to do if access is still missing.

## System requirements

| Component | Requirement |
| --- | --- |
| Operating system | macOS 13 Ventura or later |
| Processor | Apple silicon or Intel, with both architectures in the Universal archive |
| Input devices | Supported USB or Bluetooth mouse and keyboard events exposed by macOS |
| Build tools | Swift 5.9 or later and the macOS SDK. Xcode with XCTest for the test suite |

The deployment target is macOS 13. Build and test CI runs on macOS 15 for Apple silicon and Intel. Hardware checks and a macOS 13 runtime check remain part of the stable-release gate.

## Frequently asked questions

### Is Mac Input Mapper free and open source?

Yes. The code is available under the [MIT license](LICENSE). Donations are optional.

### How do I remap mouse side buttons on a Mac?

Open **Mouse**, click **Detect button** and press the side button. Choose Back, Forward, Mission Control, a keyboard shortcut or another action. Per-app profiles give the same button a different action in each app. No vendor software such as Logi Options+ is required.

### How do I zoom web pages with Ctrl + scroll on a Mac?

Turn on **Scrolling › Page zoom**. Hold Control and turn the mouse wheel up to zoom in or down to zoom out in Safari, Chrome, Edge, Firefox, Arc or Brave. Reloading or switching tabs returns the page to its normal size.

### Is there a free alternative to SteerMouse, Logi Options+ or BetterTouchTool for mouse buttons?

Mac Input Mapper is free and MIT-licensed. It covers mouse buttons, keyboard keys, smooth scrolling, page zoom and pointer speed in one native app, with no account and no telemetry.

### Can I map a mouse button to a keyboard shortcut?

Yes. Select a supported input in **Mouse**, open its action and configure a shortcut. Use a per-app profile to give the button a different action in a particular app.

### Can I disable mouse acceleration on macOS?

Open **Pointer** and enable custom pointer controls. Linear tracking depends on the driver. Test the result with your device and macOS version.

### Does it work with every keyboard and mouse?

Support depends on the events the device exposes to macOS. The [compatibility section](docs/GUIDE.md#supported-devices-and-compatibility) lists the scope and remaining physical-device checks.

### Does it need to stay open?

The Helper must keep running to apply input rules. You can close settings, enable automatic startup and choose whether the menu bar icon is visible.

### How can I pause mappings quickly?

Press **Control + Option + Shift + Command + Esc** (**⌃⌥⇧⌘ Esc**) or use the pause control in settings. Reopen settings with Spotlight if the menu bar icon is hidden. Physical emergency-chord testing is included in the release checklist.

### Where do I report a problem?

Open a [bug report](https://github.com/Anglersondev/mac-input-mapper/issues/new?template=bug.md) with the macOS version, device model, USB or Bluetooth connection, permission state and steps to reproduce. Review diagnostics before sharing them.

## Build from source

```sh
git clone https://github.com/Anglersondev/mac-input-mapper.git
cd mac-input-mapper
./scripts/build-app.sh
```

The app is written to `build/Mac Input Mapper.app`. Build a Universal app, run tests or create the release files with the following commands.

```sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
./scripts/package.sh 1.0.0
./scripts/dmg.sh
```

Local builds use ad-hoc signing. Set `SIGN_IDENTITY` to a valid certificate name for a consistent signing identity. Developer ID signing and notarization instructions are in the [distribution guide](docs/RELEASE.md). Keep signing credentials outside the repository.

## Contributing

Bug reports, device compatibility results, translation corrections and focused code contributions are welcome. Start with the [contribution guide](CONTRIBUTING.md), [code of conduct](CODE_OF_CONDUCT.md) and [changelog](CHANGELOG.md). Report vulnerabilities using the [security policy](SECURITY.md).

## License and acknowledgments

Mac Input Mapper is distributed under the [MIT license](LICENSE). The mouse engine originates from [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). Window geometry was adapted from [Rebind](https://github.com/Blinks44/rebind), with its MIT notice preserved in [REBIND-LICENSE.txt](REBIND-LICENSE.txt). [REA](https://github.com/morluto/rea) was used for static Logi Options+ analysis during development.

## About the developer and donations

Developed by **Anglerson**. Optional donations support continued development, documentation and device testing.

[Developer website](https://anglerson.com.br/) · [GitHub](https://github.com/Anglersondev) · [Donate via Pix](https://pixgg.com/Anglerson)
