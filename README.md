<img src="Resources/AppIcon.png" alt="Mac Input Mapper app icon with keyboard and mouse symbols" width="88" height="88">

# Mac Input Mapper – Free Mouse & Keyboard Remapper for Mac

**One app. Full control.**

Customize mouse buttons, remap keyboard keys, enable smooth scrolling and control mouse acceleration. Free, lightweight and open-source for macOS.

[![macOS build and tests](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml/badge.svg)](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml) [![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![macOS 13 or later](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#system-requirements)

**[Download for macOS](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0)** · [English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Support development](https://pixgg.com/Anglerson)

**Current version — 1.0.0.** This release uses ad-hoc signing and has not been notarized. Hardware validation, Developer ID signing and notarization are tracked in the [release checklist](docs/RELEASE.md).

![Native Mac Input Mapper mouse settings with button mappings and a connected Bluetooth mouse](docs/media/mouse.png)

## What is Mac Input Mapper?

Mac Input Mapper brings mouse and keyboard customization into one native macOS application. Turn an extra mouse button into a shortcut, assign a physical key to a system action, adjust scrolling and tune pointer movement from the same settings window.

The app is written in Swift with a SwiftUI interface. A separate native Helper handles input in the background. Closing the settings window quits the interface while the Helper continues applying your rules. English is the default language, with Brazilian Portuguese available in settings.

Use it to create shortcuts for everyday work, give the same button different actions in different apps, or customize an external USB or Bluetooth device using the events macOS exposes.

## Features

| Feature | Available controls |
| --- | --- |
| Mouse button remapping | Assign extra buttons to shortcuts, system actions and navigation |
| Keyboard key remapping | Capture a physical key or key combination and choose an action |
| Custom shortcuts | Configure keyboard combinations for supported mouse and keyboard inputs |
| Mouse gestures | Configure double-click, hold and drag actions for supported buttons |
| Smooth scrolling | Adjust wheel glide, scroll speed and scrolling direction |
| Mouse acceleration | Customize pointer speed and use linear tracking on supported drivers |
| Application profiles | Apply different mappings when a particular app is active |
| System and window actions | Screenshots, media, volume, desktop navigation and window layouts |
| Background operation | Start the Helper at login and choose whether to show its menu bar icon |
| Languages | English and Português (Brasil) |

## Mouse customization

Open **Mouse**, select a connected device and use **Detect button** to identify a supported input. Select its current action to open the searchable action catalog.

Examples include a side button for Back or Forward, the middle button for Mission Control, and a held button or drag gesture for a different shortcut. Double-click and hold actions can be configured from the same mapping. App-specific profiles let you use a button differently in a browser, editor or another application.

## Keyboard remapping and custom shortcuts

Open **Keyboard** and select **Record key**, or choose an input from the visual keyboard. Assign a key, shortcut or supported action, then enable the app and try it in your target application.

The action catalog includes screenshot controls, media playback, volume, screen locking, browser shortcuts, window layouts, opening an app or URL, and inserting text you explicitly configure. Search lets you find an action by its name.

Global rules follow the input signal. Keyboards that send the same signal share that mapping. Standalone modifier remapping is outside this candidate's supported input set. See [compatibility](#supported-devices-and-compatibility) before choosing a hardware-specific workflow.

![Mac Input Mapper keyboard settings with the visual keyboard and an F9 screenshot mapping](docs/media/keyboard.png)

### Screenshots with the Pebble K380s

In **Keyboard › Screenshot options**, choose **Record a key to capture a region** and press the camera key. Test repeated captures in another app. If the keyboard exposes the camera key through a proprietary Logitech action, use **Use F9 to capture a region** and try **Fn + camera**.

Screenshot actions send the native macOS screenshot shortcut. The system's screenshot settings determine where captures are saved. The physical K380s camera key still needs validation on this release candidate.

## Smooth scrolling and mouse acceleration

Build 9 of version 1.0 adds equivalent-DPI presets and a custom value in **Pointer**. Enter the hardware DPI selected on your mouse, turn off acceleration and choose a target sensitivity. The software scale ranges from one quarter to four times the reference. The selected hardware DPI is supplied by you. A paused-state message explains when pointer adjustments are suspended, and **Reapply settings** retries the current driver settings.

In **Scrolling**, adjust the wheel's speed, direction and smooth-scrolling behavior. In **Pointer**, configure pointer speed and acceleration. Linear tracking is available when the mouse driver supports the required controls.

The Helper reapplies saved pointer settings during startup, when the session resumes and when a mouse reconnects. In **General**, enable **Open at login** so this happens without opening settings. Pointer speed after logout and login remains a hardware validation item for this candidate.

## Download and install

1. Download **[MacInputMapper-1.0.0.zip](https://github.com/Anglersondev/mac-input-mapper/releases/download/v1.0.0/MacInputMapper-1.0.0.zip)** from the [release page](https://github.com/Anglersondev/mac-input-mapper/releases/tag/v1.0.0).
2. Extract the archive, move **Mac Input Mapper.app** into **Applications**, and open it.
3. In **Permissions**, review what your inputs need and grant **Accessibility** to **Mac Input Mapper Helper**.
4. Create a mapping in **Mouse** or **Keyboard**. A new configuration starts paused. Use the sidebar's play button to enable it.
5. Enable **General › Open at login** to start the Helper automatically. Approve it in macOS Login Items if prompted.

The release uses ad-hoc signing and has not been notarized. Review its release notes and the macOS security prompts before installation. A SHA-256 file is attached to the release. Put both downloaded files in the same directory and run the following command there to check the archive.

```sh
shasum -a 256 -c MacInputMapper-1.0.0.zip.sha256
```

### Upgrading from Pulso or Mouse Mapper Mac

Mac Input Mapper keeps the established Pulso bundle identifiers and local configuration directory so existing Pulso profiles can be reused. On a new setup, it imports Mouse Mapper Mac settings when available. A change of signing identity may require you to grant macOS permissions again.

Keep one remapper active while testing a mapping to avoid duplicated actions. The [privacy policy](PRIVACY.md) explains where configuration files and configured text snippets are stored.

## macOS permissions

| Permission | Purpose |
| --- | --- |
| Accessibility | Lets the Helper intercept mapped inputs and execute shortcuts or system actions |
| Input Monitoring | Used for supported mouse buttons that expose keyboard, media or HID signals |
| Login Items | Starts the Helper at login when you enable automatic startup |

Use **Permissions** in the app to review its current state. Normal screenshot actions use macOS keyboard shortcuts. Details about data handling are in [Privacy](PRIVACY.md).

## System requirements

| Component | Requirement |
| --- | --- |
| Operating system | macOS 13 Ventura or later |
| Processor | Apple silicon or Intel, with both architectures in the Universal archive |
| Input devices | Supported USB or Bluetooth mouse and keyboard events exposed by macOS |
| Build tools | Swift 5.9 or later and the macOS SDK. Xcode with XCTest for the test suite |

The deployment target is macOS 13. Build and test CI runs on macOS 15 for Apple silicon and Intel. Hardware checks and a macOS 13 runtime check remain part of the stable-release gate.

## Supported devices and compatibility

Mac Input Mapper handles standard mouse clicks, keyboard signals and supported HID inputs using macOS interfaces. Device discovery detected a Logitech Pebble K380s and a UGREEN BLE Mouse during the local audit.

Button availability depends on what macOS and the driver expose. Firmware controls, proprietary vendor features, lighting and multitouch gestures require device-specific support. Physical ANSI, ISO and ABNT2 layouts, Bluetooth reconnection and disconnects during a remap are included in the [validation matrix](docs/RELEASE.md).

## Performance, privacy and security

The interface and input engine run as separate native processes. Closing settings releases the interface, leaving the Helper to process configured inputs. The Swift package declares no external runtime dependencies.

Input is processed locally. Ordinary typing is not recorded, and the app has no telemetry service. Configured mappings, text snippets and preferences remain on the Mac. Optional diagnostics run on demand and use the authenticated local app-to-Helper channel.

The candidate adds signed-peer IPC checks, serialized configuration transactions, mandatory backups before recovering invalid configuration, and shared synthetic-key tracking. Read the [technical audit](docs/AUDIT.md), [privacy policy](PRIVACY.md) and [security policy](SECURITY.md) for evidence and limitations.

## Validation status

The audited build passed **147 XCTest tests on each of the Apple silicon and Intel CI runners**, with Universal compilation and packaging on both. The [recorded CI run](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46672290721) contains the results.

The app and Helper were also launched on an Apple silicon Mac, and the Universal ZIP was checked after extraction. Active-input performance measurements, repeated physical screenshots, pointer behavior after logout and login, and the full hardware matrix are still required for this build. See the [release checklist](docs/RELEASE.md).

## Comparing mouse and keyboard tools for Mac

Mac Input Mapper combines mouse buttons, keyboard rules, scrolling and pointer controls. When comparing it with Logi Options+, Karabiner-Elements, Mac Mouse Fix, LinearMouse, BetterMouse or SteerMouse, check the inputs and device features you need, each app's permission requirements and its current release status.

For Mac Input Mapper, the feature table describes implemented controls. The compatibility section and technical audit document the boundaries of this release candidate.

## Frequently asked questions

### Is Mac Input Mapper free and open source?

Yes. The code is available under the [MIT license](LICENSE). Donations are optional.

### Can I map a mouse button to a keyboard shortcut?

Yes. Select a supported input in **Mouse**, open its action and configure a shortcut. Use a per-app profile to give the button a different action in a particular app.

### Can I disable mouse acceleration on macOS?

Open **Pointer** and enable custom pointer controls. Linear tracking depends on the driver. Test the result with your device and macOS version.

### Does it work with every keyboard and mouse?

Support depends on the events the device exposes to macOS. The compatibility section lists the scope and remaining physical-device checks.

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

The app is written to `build/Mac Input Mapper.app`. Build a Universal app, run tests or create the candidate archive with the following commands.

```sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
./scripts/package.sh 1.0.0
```

Local builds use ad-hoc signing. Set `SIGN_IDENTITY` to a valid certificate name for a consistent signing identity. Developer ID signing and notarization instructions are in the [distribution guide](docs/RELEASE.md). Keep signing credentials outside the repository.

## Contributing

Bug reports, device compatibility results, translation corrections and focused code contributions are welcome. Start with the [contribution guide](CONTRIBUTING.md), [code of conduct](CODE_OF_CONDUCT.md) and [changelog](CHANGELOG.md). Report vulnerabilities using the [security policy](SECURITY.md).

## License and acknowledgments

Mac Input Mapper is distributed under the [MIT license](LICENSE). The mouse engine originates from [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). Window geometry was adapted from [Rebind](https://github.com/Blinks44/rebind), with its MIT notice preserved in [REBIND-LICENSE.txt](REBIND-LICENSE.txt). [REA](https://github.com/morluto/rea) was used for static Logi Options+ analysis during development.

## About the developer and donations

Developed by **Anglerson**. Optional donations support continued development, documentation and device testing.

[Developer website](https://anglerson.com.br/) · [GitHub](https://github.com/Anglersondev) · [Donate via Pix](https://pixgg.com/Anglerson)
