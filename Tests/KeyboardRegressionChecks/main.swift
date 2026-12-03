import AppKit
import Foundation
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

// Runs without XCTest, using the same production objects and isolated temporary settings.
// No actions are posted to the user's session and no hardware reports are read.
var checks = 0
func check(_ condition: @autoclosure () -> Bool, _ message: String) {
    checks += 1
    guard condition() else { fatalError("Check failed: \(message)") }
}

let directory = FileManager.default.temporaryDirectory.appendingPathComponent("mim-key-checks-\(UUID())")
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: directory) }
func store(_ name: String) -> ConfigStore { ConfigStore(url: directory.appendingPathComponent(name)) }
func event(_ code: UInt16, down: Bool, flags: CGEventFlags = []) -> CGEvent {
    let e = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)!
    e.flags = flags
    return e
}
func mediaEvent(_ code: Int, down: Bool) -> CGEvent {
    let state = down ? 0xA00 : 0xB00
    return NSEvent.otherEvent(with: .systemDefined, location: .zero, modifierFlags: [],
                              timestamp: 0, windowNumber: 0, context: nil, subtype: 8,
                              data1: (code << 16) | state, data2: -1)!.cgEvent!
}

let camera = Trigger.keyboardHID(page: Trigger.vendorConsumerPage, usage: 0x65)
let volume = Trigger.keyboardHID(page: Trigger.consumerPage, usage: 0xE9)
check(camera.isValid && camera.isKeyboard && camera.isHID, "vendor action is a keyboard HID trigger")
check(volume.isValid && volume.isKeyboard, "standard Consumer action is supported")
check(!Trigger.keyboardHID(page: 0xFF43, usage: 2).isValid, "HID++ configuration packets are not keys")
check(!Trigger.keyboardHID(page: 7, usage: 4).isValid, "raw text reports are not keyboard HID triggers")
check(!Trigger.keyboardHID(page: 12, usage: 0x238).isValid, "horizontal scrolling is not a key")
check(!Trigger.keyboardHID(page: 12, usage: 0).isValid, "null usage is ignored")
check(!Trigger.keyboardHID(page: Trigger.vendorConsumerPage, usage: 0xFFFF).isValid, "vendor null array slots are ignored")
check(Trigger.hid(page: 12, usage: 0xE9) != volume, "mouse and keyboard rules remain independent")
check(volume.canonical == .media(code: 0), "standard media has one global identity")
check(camera.canonical == camera, "unknown vendor signals retain their actual identity")
check(Trigger.key(code: 0xA0, modifiers: 0).isValid, "extended macOS key codes can be captured")
check(!Trigger.key(code: UInt16.max, modifiers: 0).isValid, "invalid Quartz sentinel is ignored")
check(Trigger.hid(page: 12, usage: 0xE9).canonical == .hid(page: 12, usage: 0xE9), "media identity does not merge mouse input")
check(SpecialKey.allCases.count == 10, "all ten action icons are available")

let saved = store("saved.json")
saved.addTrigger(camera)
saved.label(.screenshot, for: camera)
saved.setAction(.screenshotRegion, camera, .click)
saved.setAction(.back, camera, .dragDown)
let decoded = try ConfigFile.decode(ConfigFile.encode(saved.config))
check(decoded.specialKeyLabels.first?.key == .screenshot, "camera name survives reload")
let index = ActionIndex(decoded)
check(index.hasKeyboardMappings && !index.hasButtonMappings, "special keys do not enable the mouse button tap")
check(index.action(camera, .click) == .screenshotRegion, "special-key action survives reload")
check(index.action(camera, .dragDown) == nil, "mouse drag gestures are excluded for special keys")
check(index.hidTriggers(for: nil).contains(camera), "global special-key rule is indexed")
var legacy = Config()
legacy.mappings = [.init(trigger: .key(code: 101, modifiers: 0), kind: .click, action: .screenshotRegion),
                   .init(trigger: .hid(page: 12, usage: 0x224), kind: .click, action: .back)]
var oldJSON = try JSONSerialization.jsonObject(with: ConfigFile.encode(legacy)) as! [String: Any]
oldJSON.removeValue(forKey: "specialKeyLabels")
let legacyDecoded = try ConfigFile.decode(JSONSerialization.data(withJSONObject: oldJSON))
check(legacyDecoded.mappings == legacy.mappings, "existing 1.0 keyboard and mouse rules survive")
check(legacyDecoded.specialKeyLabels.isEmpty, "old settings do not need the new label field")
var mediaConfig = Config()
mediaConfig.triggers = [volume, .media(code: 0)]
mediaConfig.mappings = [.init(trigger: .media(code: 0), kind: .click, action: .back),
                        .init(trigger: volume, kind: .click, action: .screenshotRegion)]
mediaConfig.specialKeyLabels = [.init(trigger: volume, key: .volumeUp)]
let canonicalMedia = try ConfigFile.decode(ConfigFile.encode(mediaConfig))
check(canonicalMedia.triggers == [.media(code: 0)], "raw and Quartz media collapse to a single global source")
check(canonicalMedia.mappings.count == 1 && canonicalMedia.mappings.first?.action == .screenshotRegion,
      "duplicate media rules retain the last action")
check(canonicalMedia.specialKeyLabels.first?.trigger == .media(code: 0), "media labels follow canonical identity")

let concurrent = store("saved.json")
concurrent.config.scroll.speed = 2
saved.label(.search, for: camera)
saved.reload()
check(saved.config.scroll.speed == 2, "label edits preserve concurrent pointer/scroll settings")
check(saved.specialKey(for: camera) == .search, "label edit is committed")
saved.removeTrigger(camera)
check(saved.config.specialKeyLabels.isEmpty, "removing a rule removes its label")

let learningStore = store("learning.json")
learningStore.config.enabled = false
var learned: Trigger?
var emitted: [Bool] = []
let learning = KeyRemapper(store: learningStore, frontApplication: { "test.other-app" },
                           sendKey: { _, _, down, _ in emitted.append(down) })
learning.gestures.learnHandler = { learned = $0 }
check(learning.handle(.keyDown, event(21, down: true, flags: [.maskCommand, .maskShift])), "recording works outside settings while paused")
check(learned == .key(code: 21, modifiers: CGEventFlags([.maskCommand, .maskShift]).rawValue), "camera shortcut records its real combination")
check(learning.handle(.keyUp, event(21, down: false)), "recorded shortcut release is consumed")
check(!learning.hasCapturedKeys && emitted.isEmpty, "learning does not execute a mapping")
learning.gestures.learnHandler = { learned = $0 }
check(learning.handleHID(camera, pressed: true), "vendor key can be learned globally")
check(learned == camera, "vendor usage is preserved")
check(learning.handleHID(camera, pressed: false), "vendor key release is consumed")
check(!learning.handleHID(.hid(page: 12, usage: 0xE9), pressed: true), "mouse reports cannot enter keyboard learning")
learning.gestures.learnHandler = { learned = $0 }
check(learning.handle(CGEventType(rawValue: 14)!, mediaEvent(16, down: true)), "media recording works globally while paused")
check(learned == .media(code: 16), "media is learned by actual NX type rather than an F key")
check(learning.handle(CGEventType(rawValue: 14)!, mediaEvent(16, down: false)), "media recording consumes release")
learning.gestures.learnHandler = { learned = $0 }
check(learning.handle(.keyDown, event(0xA0, down: true)), "extended key is recordable outside settings")
check(learned == .key(code: 0xA0, modifiers: 0), "extended key retains its actual code")
check(learning.handle(.keyUp, event(0xA0, down: false)), "extended key release is consumed")

let heldStore = store("held.json")
let secondSpecial = Trigger.keyboardHID(page: Trigger.consumerPage, usage: 0x2A0)
let target = KeyCombo(keyCode: 46, modifiers: CGEventFlags.maskCommand.rawValue, display: "⌘M")
heldStore.setAction(.shortcut(target), camera, .click)
heldStore.setAction(.shortcut(target), secondSpecial, .click)
var front = "test.first-app"
var output: [(UInt16, Bool)] = []
let remapper = KeyRemapper(store: heldStore, frontApplication: { front },
                          sendKey: { code, _, down, _ in output.append((code, down)) })
check(remapper.handleHID(camera, pressed: true), "global camera mapping fires in another app")
check(remapper.handleHID(camera, pressed: true), "duplicate down is consumed")
check(output.count == 1 && output[0].1, "duplicate down does not produce a second action")
check(remapper.handleHID(secondSpecial, pressed: true), "second source can share an output")
front = "test.second-app"
check(remapper.handleHID(camera, pressed: false), "release follows original mapping after focus changes")
check(output.count == 1, "shared output stays held until the last source releases")
remapper.cancelHID(secondSpecial)
check(output.count == 2 && !output[1].1 && !remapper.hasCapturedKeys, "device removal releases synthetic output")
check(remapper.handleHID(camera, pressed: true), "key works after disconnect cleanup")
remapper.pause()
check(output.count == 4 && !output[3].1, "pause releases held output")
check(remapper.handleHID(camera, pressed: false), "pause consumes the pending physical release")
check(!remapper.handleHID(camera, pressed: true), "paused mapping passes through")
check(!remapper.handleHID(camera, pressed: false), "unmapped release passes through")
heldStore.config.enabled = true
front = IPC.appBundleID
check(!remapper.handleHID(camera, pressed: true), "settings controls stay accessible outside recording")

let profileStore = store("profile.json")
profileStore.setAction(.shortcut(target), camera, .click)
profileStore.config.profiles = [.init(bundleID: "test.editor", name: "Editor", path: "")]
let localTarget = KeyCombo(keyCode: 0, modifiers: 0, display: "A")
profileStore.setAction(.shortcut(localTarget), camera, .click, profile: "test.editor")
var activeApp = "test.editor"
var profileOutput: [UInt16] = []
let profiles = KeyRemapper(store: profileStore, frontApplication: { activeApp },
                          sendKey: { code, _, down, _ in if down { profileOutput.append(code) } })
check(profiles.handleHID(camera, pressed: true), "special keys honor per-app overrides")
check(profiles.handleHID(camera, pressed: false), "profile key releases normally")
check(profileOutput == [0], "editor uses its override")
activeApp = "test.browser"
check(profiles.handleHID(camera, pressed: true), "global rule applies outside the selected app")
check(profiles.handleHID(camera, pressed: false), "global key releases normally")
check(profileOutput == [0, 46], "other apps use the global fallback")

var correlation = HIDCorrelation()
let time: UInt64 = 100_000_000
correlation.record(volume, pressed: true, time: time)
check(correlation.consume(.media(0), pressed: true, time: time), "matching Consumer media event is blocked")
check(!correlation.consume(.media(1), pressed: true, time: time), "unrelated media event passes")
check(!correlation.consume(.key(101), pressed: true, time: time), "normal F9 passes despite a mapped special key")
check(correlation.consume(.media(0), pressed: true, isRepeat: true, time: time + 100_000_000), "held media repeat is blocked")
correlation.record(volume, pressed: false, time: time + 200_000_000)
check(correlation.consume(.media(0), pressed: false, time: time + 200_000_000), "matching media release is blocked")
check(!correlation.consume(.media(0), pressed: true, isRepeat: true, time: time + 300_000_000), "released media no longer blocks repeats")
correlation.record(volume, pressed: true, time: time)
correlation.forget(volume)
check(!correlation.consume(.media(0), pressed: true, isRepeat: true, time: time + 300_000_000), "disconnect clears repeat suppression")

var status = IPC.Status()
status.specialKeysReady = true
check(IPC.Status(status.userInfo)?.specialKeysReady == true, "keyboard HID readiness crosses IPC")
check(IPC.Status(["running": true])?.specialKeysReady == false, "old helpers do not falsely report special-key support")

func panel(_ major: Int, _ minor: Int) -> PermissionSettings.RemappingPanel {
    .init(version: .init(majorVersion: major, minorVersion: minor, patchVersion: 0))
}
check(panel(26, 6) == .accessibility, "older macOS uses Accessibility")
check(panel(27, 2) == .deviceControl, "macOS 27.0 through 27.2 use Device Control")
check(panel(27, 3) == .protectionOverride, "macOS 27.3 uses the panel for remapping apps")
let remapping = PermissionSettings.Pane.remapping
let listening = PermissionSettings.Pane.inputMonitoring
check(remapping.servicesToReset(status: nil).isEmpty, "missing helper status cannot reset a permission")
check(listening.servicesToReset(status: nil).isEmpty, "missing helper status cannot reset Input Monitoring")
var denied = IPC.Status()
check(remapping.servicesToReset(status: denied, panel: .protectionOverride) == ["Accessibility", "PostEvent"],
      "re-authorization clears stale decisions for the legacy and current remapping services")
denied.windowAccess = true
let liveWindowGrant = IPC.Status(denied.userInfo)
check(remapping.servicesToReset(status: liveWindowGrant, panel: .protectionOverride) == ["PostEvent"],
      "the new service is repaired without resetting a working Accessibility grant")
check(listening.servicesToReset(status: denied) == ["ListenEvent"], "input repair touches only Input Monitoring")
denied.accessibility = true
denied.inputMonitoring = true
check(remapping.servicesToReset(status: denied).isEmpty && listening.servicesToReset(status: denied).isEmpty,
      "opening settings leaves working approvals in place even while an input reader starts")
denied.hidReady = true
check(!listening.isReady(denied), "the keyboard reader is required before monitoring shows as ready")
denied.specialKeysReady = true
check(listening.isReady(denied), "monitoring is ready with both readers available")

print("Passed \(checks) keyboard and permission regression checks (no hardware input or posted actions).")
