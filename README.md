<img src="Resources/AppIcon.png" alt="Mac Input Mapper app icon with keyboard and mouse symbols" width="88" height="88">

# Mac Input Mapper – Free Mouse Button & Keyboard Remapper for Mac

Remap mouse side buttons and special keyboard keys across macOS. Create global shortcuts, set per-app profiles, zoom web pages with Ctrl + scroll and tune smooth scrolling and pointer speed with a free, open-source native app for Apple silicon and Intel Macs.

[![macOS build and tests](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml/badge.svg)](https://github.com/Anglersondev/mac-input-mapper/actions/workflows/macos.yml) [![License MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE) [![macOS 13 or later](https://img.shields.io/badge/macOS-13%2B-blue.svg)](#system-requirements)

**[Download for macOS](https://github.com/Anglersondev/mac-input-mapper/releases/latest)** · [Website](https://anglersondev.github.io/mac-input-mapper/) · [English](README.md) · [Português (Brasil)](README.pt-BR.md) · [Support development](https://pixgg.com/Anglerson)

**Current version — 1.0.0 (build 15).** This release uses ad-hoc signing and has not been notarized. Hardware validation, Developer ID signing and notarization are tracked in the [release checklist](docs/RELEASE.md).

![Native Mac Input Mapper mouse settings with button mappings and a connected Bluetooth mouse](docs/media/mouse.png)

## What is Mac Input Mapper?

Mac Input Mapper makes any mouse and keyboard feel made for your Mac. It is a free, open-source, native app that puts every mouse button, special key, scroll wheel and pointer setting in one settings window — no vendor software, no account, no telemetry.

- **Every button does something useful.** Side buttons go Back and Forward, the wheel click opens Mission Control, and a hold or drag can snap windows, take screenshots or run any shortcut.
- **Shortcuts that follow the app.** The same button can copy in your editor, close a tab in Safari and play/pause in Music.
- **Special keys, really remapped.** Camera, emoji, dictation and media keys on keyboards like the Logitech Pebble K380s are captured by their real signal and mapped globally.
- **Scrolling and zoom the way you want.** Smooth, reversible scrolling with adjustable speed, and Ctrl + scroll to zoom web pages that snap back to normal when you reload.
- **Precise pointer speed.** Set speed by equivalent DPI and turn mouse acceleration off for consistent aim.
- **Light and private.** A tiny native Helper runs in the background; everything stays on your Mac.

Mac Input Mapper brings mouse and keyboard customization into one native macOS application. Turn an extra mouse button into a shortcut, assign a physical key to a system action, adjust scrolling and tune pointer movement from the same settings window.

The app is written in Swift with a SwiftUI interface. A separate native Helper handles input in the background. Closing the settings window quits the interface while the Helper continues applying your rules. English is the default language, with Brazilian Portuguese available in settings.

Use it to create shortcuts for everyday work, give the same button different actions in different apps, or customize an external USB or Bluetooth device using the events macOS exposes.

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

## Mouse customization

Open **Mouse**, select a connected device and use **Detect button** to identify a supported input. Select its current action to open the searchable action catalog.

Examples include a side button for Back or Forward, the middle button for Mission Control, and a held button or drag gesture for a different shortcut. Double-click and hold actions can be configured from the same mapping. App-specific profiles let you use a button differently in a browser, editor or another application.

## Keyboard remapping and custom shortcuts

Open **Keyboard** and click a key on the visual keyboard to open the action catalog. Mapped keys are highlighted. Use **Detect key** for special keys, combinations or another physical layout, choose an action, then try it in your target application.

The action catalog includes screenshot controls, media playback, volume, screen locking, browser shortcuts, window layouts, opening an app or URL, and inserting text you explicitly configure. Search lets you find an action by its name.

Global rules follow the input signal. Keyboards that send the same signal share that mapping. Standalone modifier remapping is outside this candidate's supported input set. See [compatibility](#supported-devices-and-compatibility) before choosing a hardware-specific workflow.

![Native Mac Input Mapper keyboard settings with clickable physical keys and highlighted mappings](docs/media/keyboard.png)

### Logitech special keys and global capture

In **Keyboard › Special keys**, click an icon (desktop, search, back, dictation, emoji, camera, playback or volume), press that key on the keyboard **without Fn**, then choose an action. The app records the actual signal instead of assuming the camera is F9. The icon's name is saved with the rule and the actual signal appears as **Detected**. **Detect key** accepts any supported key or combination without filtering by brand.

Volume, playback and brightness use one macOS media identity to avoid duplicate HID/Quartz actions. Detection also accepts extended macOS key codes without requiring an entry in the ANSI/F1–F12 table.

The helper reads Consumer HID and the vendor Consumer page (`0xFF0C`, advertised by the K380s), alongside macOS keyboard and media events. The new keyboard HID reader does not read letters or digits. Recording can continue while another application is focused; switch with the mouse to avoid recording the app-switching shortcut.

Rules created in Keyboard are global, keep working with settings closed and support overrides in **Per app**. Keyboards sending the same signal share a rule. Mouse HID triggers remain independent of special keyboard keys.

On the [Pebble Keys 2 K380s](https://support.logi.com/hc/en-us/articles/16170851777047-Getting-Started-Pebble-Keys-2-K380s), **Fn + Esc** switches between icons and F1–F12. **1/2/3 (Easy-Switch)** change the Bluetooth connection; they are outside the ten customizable action keys. The app does not change this firmware behavior.

Screenshot actions send native macOS shortcuts and use the system's capture destination. Proprietary signals without a known Quartz equivalent can be detected without suppressing their original function. Use Diagnostics and test physical keys, repeats, reconnection and profiles before relying on a mapping. Build 12 adds the updated macOS permissions flow.

## Smooth scrolling and mouse acceleration

In **Pointer**, enter **Mouse hardware DPI reference**, then choose an equivalent-DPI preset or type a custom target and click **Apply**. Speed buttons and the slider offer direct control from 0.25× to 4×. **Applied to mouse** appears after the Helper verifies the driver properties for the selected speed. **Reapply** retries the current settings.

The hardware reference describes the DPI already selected on your mouse. Editing it changes the displayed equivalent-DPI values while retaining the current speed. Choose a preset or apply a target to change speed. Consistent equivalent-DPI sensitivity uses acceleration off.

![Mac Input Mapper pointer settings with software DPI presets, custom sensitivity and verified driver feedback](docs/media/pointer.png)

In **Scrolling**, adjust the wheel's speed, direction and smooth-scrolling behavior. Turn on **Page zoom** to zoom web pages with Control + scroll wheel: wheel up zooms in, wheel down zooms out. The page returns to normal size when you reload (⌘R), close or switch tabs, so the browser does not remember the zoom. Choose the key (Control, Option or Command), reverse the direction or keep the zoom. In **Pointer**, configure pointer speed and acceleration. Linear tracking is available when the mouse driver supports the required controls.

The Helper reapplies saved pointer settings during startup, when the session resumes and when a mouse reconnects. In **General**, enable **Open at login** so this happens without opening settings. Pointer speed after logout and login remains a hardware validation item for this candidate.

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

### Upgrading from Pulso or Mouse Mapper Mac

Mac Input Mapper keeps the established Pulso bundle identifiers and local configuration directory so existing Pulso profiles can be reused. On a new setup, it imports Mouse Mapper Mac settings when available. A change of signing identity may require you to grant macOS permissions again.

Keep one remapper active while testing a mapping to avoid duplicated actions. The [privacy policy](PRIVACY.md) explains where configuration files and configured text snippets are stored.

## macOS permissions

| Permission | Purpose |
| --- | --- |
| Remapping | Lets the helper modify inputs and send shortcuts. The pane’s name depends on the macOS version. |
| Input Monitoring | Lets the helper read special keys and supported buttons that expose keyboard, media or HID signals. |
| Login Items | Starts the Helper at login when you enable automatic startup |

**Allow helper** opens the corresponding pane and reveals the current copy in Finder. When the helper reports that access is missing, the app attempts to clear its previous decision for that access. In System Settings, choose **Add (+)** and confirm with Touch ID or your password if asked. Use **Copy path** and **⇧⌘G** in the file picker to locate the current copy.

On macOS 27.3, remapping access for general apps is under **System & App Protection Override**. Input Monitoring remains separate. Limiting control to specific apps can restrict global remapping. [Apple’s changes in macOS 27.3](https://developer.apple.com/news/?id=oqng0zjk)

## System requirements

| Component | Requirement |
| --- | --- |
| Operating system | macOS 13 Ventura or later |
| Processor | Apple silicon or Intel, with both architectures in the Universal archive |
| Input devices | Supported USB or Bluetooth mouse and keyboard events exposed by macOS |
| Build tools | Swift 5.9 or later and the macOS SDK. Xcode with XCTest for the test suite |

The deployment target is macOS 13. Build and test CI runs on macOS 15 for Apple silicon and Intel. Hardware checks and a macOS 13 runtime check remain part of the stable-release gate.

## Supported devices and compatibility

The device summary shows the Bluetooth battery percentage when macOS reports it. Readings are cached for five minutes and can be refreshed manually while settings are open. Battery queries run outside the UI thread. The Helper does not poll for battery levels. The local check reported 100% for the Pebble K380s and no battery value for the UGREEN BLE Mouse. Devices without a reported value display **Battery unavailable**.

Mac Input Mapper handles standard mouse clicks, keyboard signals and supported HID inputs using macOS interfaces. Device discovery detected a Logitech Pebble K380s and a UGREEN BLE Mouse during the local audit.

Button availability depends on what macOS and the driver expose. Firmware controls, proprietary vendor features, lighting and multitouch gestures require device-specific support. Physical ANSI, ISO and ABNT2 layouts, Bluetooth reconnection and disconnects during a remap are included in the [validation matrix](docs/RELEASE.md).

## Performance, privacy and security

The interface and input engine run as separate native processes. Closing settings releases the interface, leaving the Helper to process configured inputs. The Swift package declares no external runtime dependencies.

Input is processed locally. Ordinary typing is not recorded, and the app has no telemetry service. Configured mappings, text snippets and preferences remain on the Mac. Optional diagnostics run on demand and use the authenticated local app-to-Helper channel.

The candidate adds signed-peer IPC checks, serialized configuration transactions, mandatory backups before recovering invalid configuration, and shared synthetic-key tracking. Read the [technical audit](docs/AUDIT.md), [privacy policy](PRIVACY.md) and [security policy](SECURITY.md) for evidence and limitations.

## Validation status

The current regression suite covers input handling, configuration recovery, concurrent edits, equivalent-DPI conversion, verified pointer feedback and battery parsing. GitHub Actions runs XCTest, Universal compilation and packaging on Intel and Apple silicon. [View results for the current application code](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46704078312).

The native interface was checked on an Apple silicon Mac. Choosing 3200 equivalent DPI with a 1600 reference set 2× speed and the expected driver resolution. Choosing 1600 restored 1×. The latest authorization and physical shortcut test will be completed by the user after manual installation. Active-input performance, logout/login and the full hardware matrix remain in the [release checklist](docs/RELEASE.md).

## Comparing mouse and keyboard tools for Mac

Mac Input Mapper combines mouse buttons, keyboard rules, scrolling and pointer controls. When comparing it with Logi Options+, Karabiner-Elements, Mac Mouse Fix, LinearMouse, BetterMouse or SteerMouse, check the inputs and device features you need, each app's permission requirements and its current release status.

For Mac Input Mapper, the feature table describes implemented controls. The compatibility section and technical audit document the boundaries of this release candidate.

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
