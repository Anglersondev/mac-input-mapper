<img src="Resources/AppIcon.png" alt="Mac Input Mapper icon" width="88" height="88">

# Mac Input Mapper – Free Mouse & Keyboard Remapper for Mac

**One app. Full control.**

Customize mouse buttons, remap keyboard keys, enable smooth scrolling and control mouse acceleration. Free, lightweight and open-source for macOS.

[Português (Brasil)](README.pt-BR.md) · [MIT license](LICENSE) · [Release status and download](docs/RELEASE.md)

![Mac Input Mapper mouse settings showing middle-button and extra-button mappings on macOS](docs/media/mouse.png)

## What is Mac Input Mapper?

Remap keyboard keys and mouse buttons on macOS. Assign custom shortcuts, screenshots, media controls and window actions. Set up rules for individual apps and adjust mouse scrolling, speed and acceleration.

Mac Input Mapper is a native app for macOS 13 or later on Apple silicon and Intel. The settings window closes while Mac Input Mapper Helper runs in the background.

## Features

| Area | What you can configure |
| --- | --- |
| Mouse customization | Extra mouse buttons, double-click, hold and drag gestures |
| Keyboard remapping | Physical keys, key combinations and system actions |
| Smooth scrolling | Wheel glide, scroll speed and reverse scrolling |
| Mouse acceleration control | Pointer speed and a linear tracking option for supported drivers |
| Per-app profiles | Different actions for a supported input across apps |

## System requirements and installation

1. Put **Mac Input Mapper.app** in **Applications** and open it.
2. In **Permissions**, grant **Accessibility** to **Mac Input Mapper Helper** to run mappings. Enable **Input Monitoring** if you need mouse buttons that send keyboard, media or HID signals.
3. In **Keyboard**, select **Record key** or use the visual keyboard. In **Mouse**, select **Detect button**. Click an action to open the searchable catalog.
4. In **Pointer**, adjust speed and acceleration. In **General**, turn on **Open at login** to start the helper without showing the settings window.
5. Use the play button in the sidebar to enable Mac Input Mapper. Press **⌃⌥⇧⌘ Esc** to pause the rules. If the menu bar icon is hidden, reopen the settings from Spotlight.

For details on supported devices and [macOS permissions](PRIVACY.md), see the compatibility and privacy information below. English is the default. To switch languages, open **General › Language** and choose **Português (Brasil)**.

On first launch, Mac Input Mapper imports existing Mouse Mapper Mac settings when available. Mac Input Mapper starts paused and saves changes separately. Enable one remapper at a time to avoid duplicate actions.

## Pebble K380s screenshots

In **Keyboard**, open **Screenshot options** and choose **Record a key to capture a region**. Press the camera key, then test it in another app. If the camera key sends a Logitech-specific action, choose **Use F9 to capture a region** and press **Fn + camera**. Mac Input Mapper uses the native macOS screenshot shortcut.

## Compatibility

Mac Input Mapper maps USB and Bluetooth events exposed by macOS. Global keyboard rules apply to keyboards that send the same key signal. Proprietary buttons, firmware controls, lighting and multitouch gestures require device-specific support and are outside this release.

Mac Input Mapper reapplies pointer settings at login, when the session resumes and when the mouse reconnects. Speed and acceleration depend on the mouse driver. Retries are time-limited.

## Performance and privacy

Only the native helper remains after the settings window closes. Input events are processed locally and ordinary typing is not recorded. See the [privacy policy](PRIVACY.md) and the [technical audit](docs/AUDIT.md) for measurement conditions and limitations.

## Comparison with alternatives

Mac Input Mapper combines mouse, keyboard and pointer settings in one app. Logi Options+ offers Logitech hardware-specific features. Karabiner-Elements focuses on advanced keyboard rules. Mac Mouse Fix, LinearMouse, BetterMouse and SteerMouse offer different pointer and mouse customization workflows. Device behavior depends on the hardware and events exposed by macOS.

## Frequently asked questions

- **Can I map mouse buttons to keyboard shortcuts?** Yes, for extra mouse buttons and supported HID signals.
- **Can I turn off mouse acceleration?** Use **Pointer** on a supported driver.
- **Can it replace every vendor feature?** Standard exposed input can be mapped. Proprietary or firmware functions require model-specific support.

## About and donations

Developed by **Anglerson**. The **About** page links to the [developer’s website](https://anglerson.com.br/) and an optional [Pix donation](https://pixgg.com/Anglerson).

## Build

```sh
./scripts/build-app.sh
UNIVERSAL=1 ./scripts/build-app.sh
swift test
```

The app is written to `build/Mac Input Mapper.app`. Local builds use ad-hoc signing. Set `SIGN_IDENTITY` to your certificate name for a consistent signing identity. The SwiftPM test target uses XCTest.

The mouse engine comes from [Mouse Mapper Mac](https://github.com/Anglersondev/mac-input-mapper/tree/3827497ac287d4b9efab3d2e608b7a089a20d595). Window geometry was adapted from [Rebind](https://github.com/Blinks44/rebind) under the MIT license in `REBIND-LICENSE.txt`. [REA](https://github.com/morluto/rea) was used for static Logi Options+ analysis during development.

## Contributing and license

See [Contributing](CONTRIBUTING.md), [Security](SECURITY.md), [Changelog](CHANGELOG.md) and the [MIT license](LICENSE).
