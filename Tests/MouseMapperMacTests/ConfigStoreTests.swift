import Foundation
import XCTest
@testable import MouseMapperMacShared

final class ConfigFileTests: XCTestCase {
    private var dir: TemporaryDirectory!

    override func setUpWithError() throws {
        dir = try TemporaryDirectory()
    }

    override func tearDown() {
        dir = nil
        super.tearDown()
    }

    func testMissingFile() {
        XCTAssertEqual(ConfigFile.load(from: dir.file("config.json")), .missing)
    }

    func testWriteCreatesFolderAndReadsBackExactly() throws {
        let url = dir.url.appendingPathComponent("MouseFixPro/config.json")
        var c = Config()
        c.enabled = false
        try ConfigFile.write(c, to: url)
        XCTAssertEqual(ConfigFile.load(from: url), .loaded(c, exact: true))
    }

    func testBrokenJSONIsInvalid() throws {
        let url = dir.file("config.json")
        try Data("{ \"enabled\": tru".utf8).write(to: url)
        XCTAssertEqual(ConfigFile.load(from: url), .invalid)
    }

    func testRepairedFileIsNotExact() throws {
        let url = dir.file("config.json")
        try Data(#"{ "enabled": false, "mappings": [ { "action": { "teleport": {} }, "kind": "click", "trigger": { "button": { "_0": 3 } } } ] }"#.utf8).write(to: url)
        guard case .loaded(let c, let exact) = ConfigFile.load(from: url) else { return XCTFail("deveria ler") }
        XCTAssertFalse(c.enabled)
        XCTAssertTrue(c.mappings.isEmpty)
        XCTAssertFalse(exact, "algo foi descartado: a próxima gravação faz cópia antes")
    }

    func testBackupNameAndContent() throws {
        let url = dir.file("config.json")
        try Data("original".utf8).write(to: url)
        var parts = DateComponents()
        parts.year = 2026; parts.month = 1; parts.day = 2; parts.hour = 3; parts.minute = 4; parts.second = 5
        let date = try XCTUnwrap(Calendar.current.date(from: parts))
        let copy = try XCTUnwrap(ConfigFile.backup(url, date: date))
        XCTAssertEqual(copy.lastPathComponent, "config.backup-20260102-030405.json")
        XCTAssertEqual(try Data(contentsOf: copy), Data("original".utf8))
        XCTAssertEqual(ConfigFile.backup(url, date: date), copy, "a segunda cópia no mesmo segundo não sobrescreve a primeira")
    }

    func testBackupOfMissingFileDoesNothing() {
        XCTAssertNil(ConfigFile.backup(dir.file("config.json")))
    }

    func testFileIsHumanReadableAndStable() throws {
        let a = try ConfigFile.encode(Config())
        let b = try ConfigFile.encode(Config())
        XCTAssertEqual(a, b, "chaves ordenadas: o mesmo conteúdo gera o mesmo arquivo")
        XCTAssertTrue(String(decoding: a, as: UTF8.self).contains("\n"))
    }
}

final class ConfigStoreTests: XCTestCase {
    private var dir: TemporaryDirectory!
    private var url: URL { dir.file("config.json") }

    override func setUpWithError() throws {
        dir = try TemporaryDirectory()
    }

    override func tearDown() {
        dir = nil
        super.tearDown()
    }

    private func backups() throws -> [String] {
        try FileManager.default.contentsOfDirectory(atPath: dir.url.path).filter { $0.contains(".backup-") }
    }

    func testRenamedAppReadsThePreviousSettingsPath() throws {
        let directories = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
        let appSupport = try XCTUnwrap(directories.first)
        XCTAssertEqual(ConfigStore.fileURL, appSupport.appendingPathComponent("MouseFixPro/config.json"))
    }

    func testMissingFileIsNotCreatedUntilSomethingChanges() {
        let store = ConfigStore(url: url, notifies: false)
        XCTAssertEqual(store.config, Config())
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path))
        store.config.enabled = false
        XCTAssertEqual(ConfigFile.load(from: url), .loaded(store.config, exact: true))
    }

    /// Antes, um arquivo inválido deixava o app e o Helper com configurações diferentes.
    func testInvalidFileIsBackedUpAndReplacedRightAway() throws {
        try Data("not json".utf8).write(to: url)
        let store = ConfigStore(url: url, notifies: false)
        XCTAssertEqual(store.config, Config())
        XCTAssertEqual(ConfigFile.load(from: url), .loaded(Config(), exact: true), "os dois processos passam a ler o mesmo padrão")
        let copies = try backups()
        XCTAssertEqual(copies.count, 1)
        XCTAssertEqual(try Data(contentsOf: dir.file(copies[0])), Data("not json".utf8), "o arquivo original foi preservado")
    }

    func testRepairedFileIsBackedUpOnFirstSaveOnly() throws {
        try Data(#"{ "enabled": true, "mappings": [ { "action": { "teleport": {} }, "kind": "click", "trigger": { "button": { "_0": 3 } } } ] }"#.utf8).write(to: url)
        let store = ConfigStore(url: url, notifies: false)
        XCTAssertTrue(try backups().isEmpty, "ler não grava nada")
        store.config.showDockIcon = true
        XCTAssertEqual(try backups().count, 1)
        store.config.showDockIcon = false
        XCTAssertEqual(try backups().count, 1)
    }

    func testThrottledSavesWaitAndFlushWritesNow() {
        let store = ConfigStore(url: url, saveDelay: 60, notifies: false)
        for speed in stride(from: 0.5, through: 3, by: 0.25) { store.config.scroll.speed = speed }
        XCTAssertFalse(FileManager.default.fileExists(atPath: url.path), "nada gravado durante o arraste do controle")
        store.flush()
        guard case .loaded(let saved, _) = ConfigFile.load(from: url) else { return XCTFail("deveria ter gravado") }
        XCTAssertEqual(saved.scroll.speed, 3, "grava o valor mais recente")
    }

    func testThrottledSaveHappensByItself() {
        let store = ConfigStore(url: url, saveDelay: 0.05, notifies: false)
        store.config.enabled = false
        let written = expectation(description: "gravado")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { written.fulfill() }
        wait(for: [written], timeout: 5)
        guard case .loaded(let saved, _) = ConfigFile.load(from: url) else { return XCTFail("deveria ter gravado") }
        XCTAssertFalse(saved.enabled)
    }

    func testReloadPicksUpTheOtherProcessChange() throws {
        let store = ConfigStore(url: url, notifies: false)
        var changes = 0
        store.onChange = { changes += 1 }
        var other = Config()
        other.scroll.reverse = true
        try ConfigFile.write(other, to: url)
        store.reload()
        XCTAssertTrue(store.config.scroll.reverse)
        XCTAssertEqual(changes, 1)
        store.reload()
        XCTAssertEqual(changes, 1, "nada mudou: nada é refeito")
    }

    func testReloadSavesPendingLocalChangeFirst() {
        let store = ConfigStore(url: url, saveDelay: 60, notifies: false)
        store.config.enabled = false
        store.reload()
        XCTAssertFalse(store.config.enabled, "a mudança local não se perde")
        XCTAssertEqual(ConfigFile.load(from: url), .loaded(store.config, exact: true), "e o disco fica igual à memória")
    }

    func testReloadIgnoresBrokenFile() throws {
        let store = ConfigStore(url: url, notifies: false)
        store.config.enabled = false
        try Data("{".utf8).write(to: url)
        store.reload()
        XCTAssertFalse(store.config.enabled, "um arquivo pela metade não apaga o que já está em uso")
    }

    func testSaveFailureIsReported() throws {
        let blocker = dir.file("blocker")
        try Data().write(to: blocker)
        let store = ConfigStore(url: blocker.appendingPathComponent("config.json"), notifies: false)
        store.config.enabled = false
        XCTAssertTrue(store.saveFailed)
    }

    func testIndexFollowsChanges() {
        let store = ConfigStore(url: url, notifies: false)
        XCTAssertFalse(store.hasButtonMappings)
        store.setAction(.back, .button(3), .click)
        XCTAssertTrue(store.hasButtonMappings)
        XCTAssertEqual(store.actions(for: .button(3), app: nil), [.click: .back])
        store.setAction(nil, .button(3), .click)
        XCTAssertFalse(store.hasButtonMappings)
    }

    func testEditingHelpers() {
        let store = ConfigStore(url: url, notifies: false)
        let key = Trigger.hid(page: Trigger.keyboardPage, usage: 0x3A)
        store.addTrigger(key)
        store.addTrigger(key)
        XCTAssertEqual(store.config.triggers.filter { $0 == key }.count, 1)

        store.config.profiles = [.app("com.example.app", [])]
        store.setAction(.mute, key, .click, profile: "com.example.app")
        store.setAction(.mute, key, .click, profile: "com.example.missing")
        XCTAssertEqual(store.action(key, .click, profile: "com.example.app"), .mute)
        XCTAssertNil(store.action(key, .click), "o perfil não mexe no geral")

        store.setAction(.back, key, .hold)
        store.removeTrigger(key)
        XCTAssertFalse(store.config.triggers.contains(key))
        XCTAssertTrue(store.config.mappings.isEmpty)
        XCTAssertTrue(store.config.profiles[0].mappings.isEmpty, "remover o botão limpa os perfis também")
    }
}

final class IPCTests: XCTestCase {
    func testStatusSurvivesUserInfo() {
        var s = IPC.Status()
        s.running = true
        s.accessibility = true
        s.inputMonitoring = true
        s.hidReady = false
        s.hidError = -536_870_201
        s.helperBuild = "8"
        s.learning = true
        s.memoryMB = 12.5
        s.devices = ["Mouse|USB|046D:C077"]
        s.pointerReport = "ok"
        XCTAssertEqual(IPC.Status(s.userInfo), s)
    }

    func testStatusWithoutRunningIsRejected() {
        XCTAssertNil(IPC.Status([:]))
        XCTAssertNil(IPC.Status(["running": "yes"]))
    }

    func testSenderPID() {
        XCTAssertEqual(IPC.senderPID(["pid": 42]), 42)
        XCTAssertNil(IPC.senderPID([:]))
        XCTAssertNil(IPC.senderPID(["pid": "42"]))
        XCTAssertNil(IPC.senderPID(["pid": Int(Int32.max) + 1]))
    }

    func testHelperAndAppPathsAreInverse() {
        let app = URL(fileURLWithPath: "/Applications/Mouse Mapper Mac.app")
        let helper = IPC.helperURL(fromApp: app)
        XCTAssertEqual(helper.path, "/Applications/Mouse Mapper Mac.app/Contents/Library/LoginItems/Mouse Mapper Mac Helper.app")
        XCTAssertEqual(IPC.appURL(fromHelper: helper).standardizedFileURL.path, app.path)
    }
}
