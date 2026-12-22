import CoreGraphics
import XCTest
@testable import MacInputMapperHelper
@testable import MacInputMapperShared

final class ButtonEngineTests: XCTestCase {
    private var scheduler: FakeScheduler!
    private var index = ActionIndex()
    private var front: String?
    private var systemDoubleClick: TimeInterval = 0.5
    private var performed: [Action] = []
    private var passedThrough: [(Trigger, CGEventFlags)] = []
    private var replayed: [(Int, CGPoint)] = []
    private var tracking: [Bool] = []
    private var engine: ButtonEngine!

    private let back = Trigger.button(3)
    private let middle = Trigger.button(2)
    private let hidBack = Trigger.hid(page: Trigger.consumerPage, usage: 0x224)

    override func setUp() {
        super.setUp()
        scheduler = FakeScheduler()
        performed = []
        passedThrough = []
        replayed = []
        tracking = []
        front = nil
        systemDoubleClick = 0.5
        engine = ButtonEngine(environment: .init(
            actions: { [unowned self] trigger, app in self.index.actions(for: trigger, app: app) },
            frontApp: { [unowned self] in self.front },
            doubleClickInterval: { [unowned self] in self.systemDoubleClick },
            perform: { [unowned self] in self.performed.append($0) },
            passthrough: { [unowned self] in self.passedThrough.append(($0, $1)) },
            replayPress: { [unowned self] in self.replayed.append(($0, $1)) },
            scheduler: scheduler))
        engine.onDragTrackingChange = { [unowned self] in self.tracking.append($0) }
    }

    private func configure(_ mappings: [Mapping], profiles: [AppProfile] = []) {
        index = ActionIndex(Config.with(mappings, profiles: profiles))
    }

    private func click(_ trigger: Trigger) {
        XCTAssertTrue(engine.press(trigger))
        XCTAssertTrue(engine.release(trigger))
    }

    // MARK: Clique

    func testClickWithoutDoubleClickRunsOnRelease() {
        configure([.map(back, .click, .missionControl)])
        XCTAssertTrue(engine.press(back))
        XCTAssertEqual(performed, [], "nada roda no aperto")
        XCTAssertTrue(engine.release(back))
        XCTAssertEqual(performed, [.missionControl])
        XCTAssertTrue(engine.isIdle)
        XCTAssertEqual(scheduler.pendingCount, 0, "sem clique duplo, nada fica agendado")
    }

    func testUnmappedButtonIsNotTouched() {
        configure([.map(back, .click, .missionControl)])
        XCTAssertFalse(engine.press(.button(5)))
        XCTAssertFalse(engine.release(.button(5)))
        XCTAssertEqual(performed, [])
        XCTAssertTrue(passedThrough.isEmpty)
        XCTAssertTrue(engine.isIdle)
    }

    func testRepeatedPressWhileHeldIsSwallowedOnce() {
        configure([.map(back, .click, .missionControl)])
        XCTAssertTrue(engine.press(back))
        XCTAssertTrue(engine.press(back), "um aperto duplicado do mesmo botão é engolido")
        XCTAssertTrue(engine.release(back))
        XCTAssertFalse(engine.release(back), "a segunda soltura não tem aperto")
        XCTAssertEqual(performed, [.missionControl], "a ação roda uma vez só")
    }

    // MARK: Clique duplo

    func testDoubleClickRunsDoubleAction() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        XCTAssertEqual(performed, [], "o primeiro clique espera o segundo")
        click(back)
        XCTAssertEqual(performed, [.missionControl])
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.missionControl], "o clique simples não roda depois do duplo")
        XCTAssertTrue(engine.isIdle)
    }

    func testSingleClickRunsAfterDoubleClickWindow() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        scheduler.advance(by: 0.29)
        XCTAssertEqual(performed, [])
        scheduler.advance(by: 0.02)
        XCTAssertEqual(performed, [.back], "a janela é no máximo 0,3 s")
    }

    func testSecondPressInsideWindowCountsEvenWhenReleasedLater() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        scheduler.advance(by: 0.25)
        XCTAssertTrue(engine.press(back))
        scheduler.advance(by: 0.12)
        XCTAssertEqual(performed, [], "o prazo vale até o segundo aperto, não até a soltura")
        XCTAssertTrue(engine.release(back))
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.missionControl])
        XCTAssertTrue(engine.isIdle)
    }

    func testSecondPressAfterWindowIsAnotherClick() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        scheduler.advance(by: 0.31)
        click(back)
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.back, .back])
        XCTAssertTrue(engine.isIdle)
    }

    func testHoldOnSecondPressStillRunsTheFirstClick() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl), .map(back, .hold, .showDesktop)])
        click(back)
        scheduler.advance(by: 0.1)
        XCTAssertTrue(engine.press(back))
        scheduler.advance(by: 0.4)
        XCTAssertEqual(performed, [.back, .showDesktop])
        XCTAssertTrue(engine.release(back))
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.back, .showDesktop])
        XCTAssertTrue(engine.isIdle)
    }

    func testDragGestureOnSecondPressStillRunsTheFirstClick() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl), .map(back, .dragRight, .spaceRight)])
        click(back)
        scheduler.advance(by: 0.1)
        XCTAssertTrue(engine.press(back))
        engine.move(dx: 80, dy: 0)
        XCTAssertEqual(performed, [.back, .spaceRight])
        XCTAssertTrue(engine.release(back))
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.back, .spaceRight])
        XCTAssertTrue(engine.isIdle)
    }

    func testDoubleClickWindowFollowsShorterSystemSetting() {
        systemDoubleClick = 0.2
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        scheduler.advance(by: 0.21)
        XCTAssertEqual(performed, [.back])
    }

    func testDoubleClickOnlyMappingKeepsNativeSingleClick() {
        configure([.map(back, .doubleClick, .missionControl)])
        click(back)
        scheduler.advance(by: 0.31)
        XCTAssertEqual(performed, [])
        XCTAssertEqual(passedThrough.map { $0.0 }, [back], "o clique simples volta a ser o original")
    }

    // MARK: Segurar

    func testHoldRunsAfterDelayAndSkipsClick() {
        configure([.map(back, .click, .back), .map(back, .hold, .missionControl)])
        XCTAssertTrue(engine.press(back))
        scheduler.advance(by: 0.34)
        XCTAssertEqual(performed, [])
        scheduler.advance(by: 0.02)
        XCTAssertEqual(performed, [.missionControl])
        XCTAssertTrue(engine.release(back))
        XCTAssertEqual(performed, [.missionControl], "soltar depois de segurar não clica")
    }

    func testShortPressDoesNotHold() {
        configure([.map(back, .click, .back), .map(back, .hold, .missionControl)])
        XCTAssertTrue(engine.press(back))
        scheduler.advance(by: 0.2)
        XCTAssertTrue(engine.release(back))
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [.back])
        XCTAssertEqual(scheduler.pendingCount, 0, "o timer de segurar foi cancelado")
    }

    // MARK: Arrastar

    func testDragGestureRunsOnceAndSkipsClick() {
        configure([.map(back, .click, .back), .map(back, .dragUp, .missionControl)])
        XCTAssertTrue(engine.press(back))
        XCTAssertEqual(tracking, [true], "o movimento só é observado com gesto de arrastar")
        engine.move(dx: 0, dy: -30)
        XCTAssertEqual(performed, [])
        engine.move(dx: 5, dy: -35)
        XCTAssertEqual(performed, [.missionControl])
        XCTAssertEqual(tracking, [true, false], "depois do gesto, o movimento deixa de ser observado")
        engine.move(dx: 0, dy: -100)
        XCTAssertTrue(engine.release(back))
        XCTAssertEqual(performed, [.missionControl])
    }

    func testDragDirectionIsTheDominantAxis() {
        configure([.map(back, .dragLeft, .spaceLeft), .map(back, .dragDown, .missionControl)])
        XCTAssertTrue(engine.press(back))
        engine.move(dx: -70, dy: 20)
        XCTAssertEqual(performed, [.spaceLeft])
        XCTAssertTrue(engine.release(back))
    }

    func testSmallMovementStillClicks() {
        configure([.map(back, .click, .back), .map(back, .dragUp, .missionControl)])
        XCTAssertTrue(engine.press(back))
        engine.move(dx: 10, dy: -20)
        XCTAssertTrue(engine.release(back))
        XCTAssertEqual(performed, [.back])
        XCTAssertEqual(tracking, [true, false])
    }

    func testUnmappedDragDirectionStartsOver() {
        configure([.map(back, .dragUp, .missionControl)])
        XCTAssertTrue(engine.press(back))
        engine.move(dx: 70, dy: 0) // direita, sem ação
        XCTAssertEqual(performed, [])
        engine.move(dx: 0, dy: -61)
        XCTAssertEqual(performed, [.missionControl], "a contagem recomeça depois de uma direção sem ação")
        XCTAssertTrue(engine.release(back))
    }

    func testDragEventsOfGestureButtonAreSwallowed() {
        configure([.map(back, .dragUp, .missionControl)])
        XCTAssertTrue(engine.press(back, location: .zero))
        XCTAssertTrue(engine.dragged(back, dx: 50, dy: 0))
        XCTAssertTrue(replayed.isEmpty)
        XCTAssertTrue(engine.release(back))
    }

    /// Antes, configurar só o clique duplo do botão do meio quebrava o arraste com ele.
    func testButtonWithoutDragGestureFallsBackToNativeDrag() {
        configure([.map(middle, .doubleClick, .missionControl)])
        let start = CGPoint(x: 100, y: 200)
        XCTAssertTrue(engine.press(middle, location: start))
        XCTAssertTrue(engine.dragged(middle, dx: 3, dy: 4), "tremida pequena continua engolida")
        XCTAssertTrue(replayed.isEmpty)
        XCTAssertTrue(engine.dragged(middle, dx: 8, dy: 0), "o evento que passa do limite chegaria antes do aperto")
        XCTAssertEqual(replayed.count, 1)
        XCTAssertEqual(replayed.first?.0, 2)
        XCTAssertEqual(replayed.first?.1, start, "o aperto volta no ponto original")
        XCTAssertFalse(engine.dragged(middle, dx: 20, dy: 0), "o resto do arraste passa para o app")
        XCTAssertFalse(engine.release(middle), "a soltura também passa")
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [])
        XCTAssertTrue(passedThrough.isEmpty, "nenhum clique extra")
        XCTAssertTrue(engine.isIdle)
    }

    func testNativeDragAfterFirstClickDeliversThatClickFirst() {
        configure([.map(middle, .doubleClick, .missionControl)])
        click(middle)
        XCTAssertTrue(engine.press(middle, location: .zero))
        XCTAssertTrue(engine.dragged(middle, dx: 20, dy: 0))
        XCTAssertEqual(passedThrough.map { $0.0 }, [middle], "o primeiro clique sai antes do arraste")
        XCTAssertEqual(replayed.count, 1)
        XCTAssertFalse(engine.release(middle))
        XCTAssertEqual(performed, [])
    }

    func testNativeDragCancelsHold() {
        configure([.map(middle, .hold, .missionControl)])
        XCTAssertTrue(engine.press(middle, location: .zero))
        XCTAssertTrue(engine.dragged(middle, dx: 0, dy: 15))
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [], "arrastar não vira segurar")
        XCTAssertFalse(engine.release(middle))
    }

    // MARK: HID e perfis por app

    func testHIDTriggerMappedOnlyInAnotherAppReplaysOriginalOnRelease() {
        configure([], profiles: [.app("com.example.a", [.map(hidBack, .click, .missionControl)])])
        front = "com.example.b"
        XCTAssertFalse(engine.press(hidBack, modifiers: CGEventFlags.maskShift))
        XCTAssertTrue(passedThrough.isEmpty)
        XCTAssertFalse(engine.release(hidBack))
        XCTAssertEqual(passedThrough.count, 1)
        XCTAssertEqual(passedThrough.first?.0, hidBack)
        XCTAssertEqual(passedThrough.first?.1, CGEventFlags.maskShift)
        XCTAssertEqual(performed, [])
    }

    func testAppProfileOverridesOnlyItsOwnKinds() {
        configure([.map(back, .click, .back), .map(back, .hold, .missionControl)],
                  profiles: [.app("com.example.editor", [.map(back, .click, .closeTab)])])
        front = "com.example.editor"
        click(back)
        XCTAssertEqual(performed, [.closeTab])
        XCTAssertTrue(engine.press(back))
        scheduler.advance(by: 0.4)
        XCTAssertEqual(performed, [.closeTab, .missionControl], "segurar continua vindo do geral")
        XCTAssertTrue(engine.release(back))

        front = "com.example.other"
        click(back)
        XCTAssertEqual(performed, [.closeTab, .missionControl, .back])
    }

    func testProfileCanDisableButtonWithDoNothing() {
        configure([.map(back, .click, .back)], profiles: [.app("com.example.game", [.map(back, .click, .none)])])
        front = "com.example.game"
        click(back)
        XCTAssertEqual(performed, [Action.none])
        XCTAssertTrue(passedThrough.isEmpty)
    }

    // MARK: Detecção de botão

    func testLearningCapturesNextPressAndSwallowsItsRelease() {
        configure([.map(back, .click, .back)])
        var learned: [Trigger] = []
        var changes: [Bool] = []
        engine.onLearningChange = { changes.append($0) }
        engine.learnHandler = { learned.append($0) }
        XCTAssertTrue(engine.isLearning)
        XCTAssertTrue(engine.press(back))
        XCTAssertEqual(learned, [back])
        XCTAssertFalse(engine.isLearning)
        XCTAssertFalse(engine.isIdle, "a soltura ainda vai chegar")
        XCTAssertTrue(engine.release(back))
        XCTAssertTrue(engine.isIdle)
        XCTAssertEqual(performed, [], "detectar não executa a ação")
        XCTAssertEqual(changes, [true, false])
    }

    func testLearnedButtonDragIsSwallowed() {
        engine.learnHandler = { _ in }
        XCTAssertTrue(engine.press(middle, location: .zero))
        XCTAssertTrue(engine.dragged(middle, dx: 50, dy: 0))
        XCTAssertTrue(replayed.isEmpty)
        XCTAssertTrue(engine.release(middle))
    }

    // MARK: Recuperação

    func testResetKeepsSwallowedReleasePaired() {
        configure([.map(back, .click, .back), .map(back, .hold, .missionControl)])
        XCTAssertTrue(engine.press(back))
        engine.reset() // ex.: Mouse Mapper Mac desligado com o botão apertado
        scheduler.advance(by: 1)
        XCTAssertTrue(engine.release(back), "o app nunca viu o aperto; não pode ver uma soltura solta")
        XCTAssertEqual(performed, [])
        XCTAssertTrue(engine.isIdle)
    }

    func testResetDropsPendingClick() {
        configure([.map(back, .click, .back), .map(back, .doubleClick, .missionControl)])
        click(back)
        engine.reset()
        scheduler.advance(by: 1)
        XCTAssertEqual(performed, [])
        XCTAssertTrue(engine.isIdle)
    }

    func testForgetAllClearsEverythingBeforeSleep() {
        configure([.map(back, .click, .back), .map(hidBack, .click, .missionControl)])
        XCTAssertTrue(engine.press(back))
        XCTAssertTrue(engine.press(hidBack))
        engine.forgetAll()
        XCTAssertTrue(engine.isIdle)
        XCTAssertFalse(engine.release(back))
        XCTAssertFalse(engine.release(hidBack))
        XCTAssertEqual(performed, [])
    }

    func testCancelForgetsPressOfRemovedDevice() {
        configure([.map(hidBack, .click, .missionControl), .map(hidBack, .hold, .back)])
        XCTAssertTrue(engine.press(hidBack))
        engine.cancel(hidBack)
        scheduler.advance(by: 1)
        XCTAssertFalse(engine.release(hidBack))
        XCTAssertEqual(performed, [])
        XCTAssertTrue(engine.isIdle)
    }

    func testClearNativePressesKeepsHIDPairs() {
        configure([.map(back, .click, .back), .map(hidBack, .click, .missionControl)])
        XCTAssertTrue(engine.press(back))
        engine.reset()
        engine.clearNativePresses() // Acessibilidade revogada: o tap de botões não existe mais
        XCTAssertTrue(engine.isIdle)
        XCTAssertFalse(engine.release(back))
    }

    func testTwoButtonsAtTheSameTimeAreIndependent() {
        configure([.map(back, .click, .back), .map(.button(4), .click, .forward)])
        XCTAssertTrue(engine.press(back))
        XCTAssertTrue(engine.press(.button(4)))
        XCTAssertTrue(engine.release(.button(4)))
        XCTAssertTrue(engine.release(back))
        XCTAssertEqual(performed, [.forward, .back])
    }
}
