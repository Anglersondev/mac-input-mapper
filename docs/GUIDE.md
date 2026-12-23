# Mac Input Mapper user guide

[README](../README.md) · [Português (Brasil)](GUIDE.pt-BR.md)

## Mouse customization

Open **Mouse**, select a connected device and use **Detect button** to identify a supported input. Select its current action to open the searchable action catalog.

Examples include a side button for Back or Forward, the middle button for Mission Control, and a held button or drag gesture for a different shortcut. Double-click and hold actions can be configured from the same mapping. App-specific profiles let you use a button differently in a browser, editor or another application.

## Keyboard remapping and custom shortcuts

Open **Keyboard** and click a key on the visual keyboard to open the action catalog. Mapped keys are highlighted. Use **Detect key** for special keys, combinations or another physical layout, choose an action, then try it in your target application.

The action catalog includes screenshot controls, media playback, volume, screen locking, browser shortcuts, window layouts, opening an app or URL, and inserting text you explicitly configure. Search lets you find an action by its name.

Global rules follow the input signal. Keyboards that send the same signal share that mapping. Standalone modifier remapping is not supported. See [compatibility](#supported-devices-and-compatibility) before choosing a hardware-specific workflow.

![Native Mac Input Mapper keyboard settings with clickable physical keys and highlighted mappings](media/keyboard.png)

### Logitech special keys and global capture

In **Keyboard › Special keys**, click an icon (desktop, search, back, dictation, emoji, camera, playback or volume), press that key on the keyboard **without Fn**, then choose an action. The app records the actual signal instead of assuming the camera is F9. The icon's name is saved with the rule and the actual signal appears as **Detected**. **Detect key** accepts any supported key or combination without filtering by brand.

Volume, playback and brightness use one macOS media identity to avoid duplicate HID/Quartz actions. Detection also accepts extended macOS key codes without requiring an entry in the ANSI/F1–F12 table.

The helper reads Consumer HID and the vendor Consumer page (`0xFF0C`, advertised by the K380s), alongside macOS keyboard and media events. The new keyboard HID reader does not read letters or digits. Recording can continue while another application is focused; switch with the mouse to avoid recording the app-switching shortcut.

Rules created in Keyboard are global, keep working with settings closed and support overrides in **Per app**. Keyboards sending the same signal share a rule. Mouse HID triggers remain independent of special keyboard keys.

On the [Pebble Keys 2 K380s](https://support.logi.com/hc/en-us/articles/16170851777047-Getting-Started-Pebble-Keys-2-K380s), **Fn + Esc** switches between icons and F1–F12. **1/2/3 (Easy-Switch)** change the Bluetooth connection; they are outside the ten customizable action keys. The app does not change this firmware behavior.

Screenshot actions send native macOS shortcuts and use the system's capture destination. Proprietary signals without a known Quartz equivalent can be detected without suppressing their original function. Use Diagnostics and test physical keys, repeats, reconnection and profiles before relying on a mapping.

## Smooth scrolling and mouse acceleration

In **Pointer**, enter **Mouse hardware DPI reference**, then choose an equivalent-DPI preset or type a custom target and click **Apply**. Speed buttons and the slider offer direct control from 0.25× to 4×. **Applied to mouse** appears after the Helper verifies the driver properties for the selected speed. **Reapply** retries the current settings.

The hardware reference describes the DPI already selected on your mouse. Editing it changes the displayed equivalent-DPI values while retaining the current speed. Choose a preset or apply a target to change speed. Consistent equivalent-DPI sensitivity uses acceleration off.

![Mac Input Mapper pointer settings with software DPI presets, custom sensitivity and verified driver feedback](media/pointer.png)

In **Scrolling**, adjust the wheel's speed, direction and smooth-scrolling behavior. Turn on **Page zoom** to zoom web pages with Control + scroll wheel: wheel up zooms in, wheel down zooms out. The page returns to normal size when you reload (⌘R), close or switch tabs, so the browser does not remember the zoom. Choose the key (Control, Option or Command), reverse the direction or keep the zoom. In **Pointer**, configure pointer speed and acceleration. Linear tracking is available when the mouse driver supports the required controls.

The Helper reapplies saved pointer settings during startup, when the session resumes and when a mouse reconnects. In **General**, enable **Open at login** so this happens without opening settings. Pointer speed after logout and login remains a hardware validation item.

## macOS permissions

**Allow helper** opens the corresponding pane and reveals the current copy in Finder. When the helper reports that access is missing, the app attempts to clear its previous decision for that access. In System Settings, choose **Add (+)** and confirm with Touch ID or your password if asked. Use **Copy path** and **⇧⌘G** in the file picker to locate the current copy.

On macOS 27.3, remapping access for general apps is under **System & App Protection Override**. Input Monitoring remains separate. Limiting control to specific apps can restrict global remapping. [Apple’s changes in macOS 27.3](https://developer.apple.com/news/?id=oqng0zjk)

## Upgrading from Pulso or Mouse Mapper Mac

Mac Input Mapper keeps the established Pulso bundle identifiers and local configuration directory so existing Pulso profiles can be reused. On a new setup, it imports Mouse Mapper Mac settings when available. A change of signing identity may require you to grant macOS permissions again.

Keep one remapper active while testing a mapping to avoid duplicated actions. The [privacy policy](../PRIVACY.md) explains where configuration files and configured text snippets are stored.

## Supported devices and compatibility

The device summary shows the Bluetooth battery percentage when macOS reports it. Readings are cached for five minutes and can be refreshed manually while settings are open. Battery queries run outside the UI thread. The Helper does not poll for battery levels. The local check reported 100% for the Pebble K380s and no battery value for the UGREEN BLE Mouse. Devices without a reported value display **Battery unavailable**.

Mac Input Mapper handles standard mouse clicks, keyboard signals and supported HID inputs using macOS interfaces. Device discovery detected a Logitech Pebble K380s and a UGREEN BLE Mouse during the local audit.

Button availability depends on what macOS and the driver expose. Firmware controls, proprietary vendor features, lighting and multitouch gestures require device-specific support. Physical ANSI, ISO and ABNT2 layouts, Bluetooth reconnection and disconnects during a remap are included in the [validation matrix](RELEASE.md).

## Performance, privacy and security

The interface and input engine run as separate native processes. Closing settings releases the interface, leaving the Helper to process configured inputs. The Swift package declares no external runtime dependencies.

Input is processed locally. Ordinary typing is not recorded, and the app has no telemetry service. Configured mappings, text snippets and preferences remain on the Mac. Optional diagnostics run on demand and use the authenticated local app-to-Helper channel.

The app uses signed-peer IPC checks, serialized configuration transactions, mandatory backups before recovering invalid configuration, and shared synthetic-key tracking. Read the [technical audit](AUDIT.md), [privacy policy](../PRIVACY.md) and [security policy](../SECURITY.md) for evidence and limitations.

## Validation status

The current regression suite covers input handling, configuration recovery, concurrent edits, equivalent-DPI conversion, verified pointer feedback and battery parsing. GitHub Actions runs XCTest, Universal compilation and packaging on Intel and Apple silicon. [View results for the current application code](https://github.com/Anglersondev/mac-input-mapper/actions/runs/46704078312).

The native interface was checked on an Apple silicon Mac. Choosing 3200 equivalent DPI with a 1600 reference set 2× speed and the expected driver resolution. Choosing 1600 restored 1×. Physical shortcuts, active-input performance, logout/login and the full hardware matrix are still pending in the [release checklist](RELEASE.md).

## Comparing mouse and keyboard tools for Mac

Mac Input Mapper combines mouse buttons, keyboard rules, scrolling and pointer controls. When comparing it with Logi Options+, Karabiner-Elements, Mac Mouse Fix, LinearMouse, BetterMouse or SteerMouse, check the inputs and device features you need, each app's permission requirements and its current release status.

For Mac Input Mapper, the [feature table](../README.md#features) describes implemented controls. The compatibility section and technical audit document its limits.
