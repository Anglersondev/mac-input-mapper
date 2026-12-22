import CoreGraphics
import Foundation
import MacInputMapperShared

/// Transforma apertos e solturas em clique, clique duplo, segurar e arrastar, e dispara as ações.
/// Roda inteiro na main thread.
///
/// Não fala com o sistema diretamente: tudo o que ele precisa (ações configuradas, app da
/// frente, relógio, execução das ações) chega pelo `Environment`. Assim os testes conseguem
/// simular cliques e o tempo sem mouse, sem permissões e sem esperar.
final class ButtonEngine {
    struct Environment {
        /// Ações configuradas para o gatilho no app indicado (perfil do app por cima do geral).
        var actions: (Trigger, String?) -> [ClickKind: Action]
        var frontApp: () -> String?
        /// Intervalo de clique duplo do macOS. O motor usa no máximo 0,3 s.
        var doubleClickInterval: () -> TimeInterval
        var perform: (Action) -> Void
        /// Reproduz o comportamento original de um gatilho interceptado que não tem ação para esse uso.
        var passthrough: (Trigger, CGEventFlags) -> Void
        /// Devolve ao sistema o aperto de um botão de mouse que tinha sido engolido.
        var replayPress: (Int, CGPoint) -> Void
        var scheduler: Scheduler
    }

    private struct Press {
        var actions: [ClickKind: Action]
        var modifiers: CGEventFlags
        /// Onde o botão foi apertado (só botões de mouse).
        var location: CGPoint?
        var dx: CGFloat = 0
        var dy: CGFloat = 0
        /// Deslocamento com o próprio botão apertado, para reconhecer um arraste comum.
        var travelX: CGFloat = 0
        var travelY: CGFloat = 0
        var consumed = false
        /// Virou arraste nativo: o app recebeu o aperto e recebe o resto normalmente.
        var native = false
        var holdTimer: ScheduledWork?
        let hasDrag: Bool
    }

    private struct PendingClick {
        let work: ScheduledWork
        let press: Press
    }

    private let env: Environment
    private var presses: [Trigger: Press] = [:]
    private var pendingClick: [Trigger: PendingClick] = [:]
    /// Gatilhos apertados sem ação neste app: o comportamento original volta na soltura.
    private var passthroughOnRelease: [Trigger: CGEventFlags] = [:]
    /// Apertos engolidos cuja soltura também precisa ser engolida (detecção, desligamento no meio do clique).
    private var learnedAndHeld: Set<Trigger> = []

    /// Quando definido, o próximo botão apertado vai para cá em vez de disparar ação.
    var learnHandler: ((Trigger) -> Void)? {
        didSet { onLearningChange?(learnHandler != nil) }
    }
    var onLearningChange: ((Bool) -> Void)?
    /// Liga/desliga o rastreamento de movimento (só fica ativo enquanto um botão com gesto de arrastar está apertado).
    var onDragTrackingChange: ((Bool) -> Void)?

    let holdDelay: TimeInterval = 0.35
    let dragThreshold: CGFloat = 60
    /// Um botão sem gesto de arrastar que se move mais do que isso apertado vira um arraste comum
    /// (por exemplo, arrastar com o botão do meio para mover a tela em apps de desenho e CAD).
    let nativeDragThreshold: CGFloat = 10
    private var doubleClickWindow: TimeInterval { min(env.doubleClickInterval(), 0.3) }

    init(environment: Environment) {
        env = environment
    }

    var isLearning: Bool { learnHandler != nil }

    /// Nenhum botão apertado, nenhum clique esperando o segundo toque.
    var isIdle: Bool {
        presses.isEmpty && pendingClick.isEmpty && passthroughOnRelease.isEmpty && learnedAndHeld.isEmpty
    }

    /// Retorna true se o evento original deve ser engolido.
    func press(_ trigger: Trigger, modifiers: CGEventFlags = [], location: CGPoint? = nil) -> Bool {
        if let learn = learnHandler {
            learnHandler = nil
            learnedAndHeld.insert(trigger)
            learn(trigger)
            return true
        }
        if isHeld(trigger) { return true }
        let actions = env.actions(trigger, env.frontApp())
        guard !actions.isEmpty else {
            // Gatilho HID mapeado em outro app: o monitor já engoliu o evento, então devolvemos o original.
            if trigger.isHID { passthroughOnRelease[trigger] = modifiers }
            return false
        }
        var p = Press(actions: actions, modifiers: modifiers, location: location,
                      hasDrag: ClickKind.drags.contains { actions[$0] != nil })
        if actions[.hold] != nil {
            p.holdTimer = env.scheduler.schedule(after: holdDelay) { [weak self] in self?.fireHold(trigger) }
        }
        presses[trigger] = p
        // O segundo aperto chegou a tempo: a soltura decide, sem o prazo vencer no meio dele.
        if actions[.doubleClick] != nil { pendingClick[trigger]?.work.cancel() }
        updateDragTracking()
        return true
    }

    /// Retorna true se o evento original deve ser engolido.
    func release(_ trigger: Trigger) -> Bool {
        if learnedAndHeld.remove(trigger) != nil { return true }
        if let mods = passthroughOnRelease.removeValue(forKey: trigger) {
            env.passthrough(trigger, mods)
            return false
        }
        guard let p = presses.removeValue(forKey: trigger) else { return false }
        p.holdTimer?.cancel()
        updateDragTracking()
        // O app recebeu o aperto (arraste nativo): a soltura precisa chegar até ele.
        if p.native { return false }
        if p.consumed { return true }

        if let double = p.actions[.doubleClick] {
            if let pending = pendingClick.removeValue(forKey: trigger) {
                pending.work.cancel()
                env.perform(double)
            } else {
                let work = env.scheduler.schedule(after: doubleClickWindow) { [weak self] in
                    guard let self, let pending = self.pendingClick.removeValue(forKey: trigger) else { return }
                    self.click(trigger, pending.press)
                }
                pendingClick[trigger] = PendingClick(work: work, press: p)
            }
        } else {
            click(trigger, p)
        }
        return true
    }

    func isHeld(_ trigger: Trigger) -> Bool { presses[trigger] != nil || learnedAndHeld.contains(trigger) }

    /// Movimento do ponteiro enquanto algum botão com gesto de arrastar está apertado.
    func move(dx: CGFloat, dy: CGFloat) {
        for (trigger, var p) in presses where !p.consumed && !p.native && p.hasDrag {
            p.dx += dx
            p.dy += dy
            if p.dx * p.dx + p.dy * p.dy >= dragThreshold * dragThreshold {
                let kind: ClickKind = abs(p.dx) > abs(p.dy)
                    ? (p.dx > 0 ? .dragRight : .dragLeft)
                    : (p.dy > 0 ? .dragDown : .dragUp)
                if let action = p.actions[kind] {
                    p.consumed = true
                    p.holdTimer?.cancel()
                    p.holdTimer = nil
                    presses[trigger] = p
                    flushPendingClick(trigger)
                    env.perform(action)
                    continue
                }
                p.dx = 0
                p.dy = 0
            }
            presses[trigger] = p
        }
        updateDragTracking()
    }

    /// Evento de arraste do próprio botão (otherMouseDragged). Retorna true se deve ser engolido.
    ///
    /// Antes, todo arraste de um botão configurado era engolido, mesmo sem gesto de arrastar:
    /// configurar só o clique duplo do botão do meio, por exemplo, quebrava o arraste com ele.
    /// Agora, passando de `nativeDragThreshold`, o aperto é devolvido ao app e o arraste segue normal.
    func dragged(_ trigger: Trigger, dx: CGFloat, dy: CGFloat) -> Bool {
        if learnedAndHeld.contains(trigger) { return true }
        guard var p = presses[trigger] else { return false }
        if p.native { return false }
        if p.hasDrag || p.consumed { return true }
        p.travelX += dx
        p.travelY += dy
        guard p.travelX * p.travelX + p.travelY * p.travelY >= nativeDragThreshold * nativeDragThreshold,
              case .button(let button) = trigger, let location = p.location else {
            presses[trigger] = p
            return true
        }
        p.holdTimer?.cancel()
        p.holdTimer = nil
        p.native = true
        presses[trigger] = p
        flushPendingClick(trigger)
        env.replayPress(button, location)
        updateDragTracking()
        // Este evento chegaria antes do aperto reproduzido; os próximos já passam.
        return true
    }

    /// O segundo aperto virou outra coisa (segurar, arrastar): o primeiro clique acontece antes dela.
    private func flushPendingClick(_ trigger: Trigger) {
        guard let pending = pendingClick.removeValue(forKey: trigger) else { return }
        pending.work.cancel()
        click(trigger, pending.press)
    }

    private func click(_ trigger: Trigger, _ p: Press) {
        if let action = p.actions[.click] {
            env.perform(action)
        } else {
            env.passthrough(trigger, p.modifiers)
        }
    }

    private func fireHold(_ trigger: Trigger) {
        guard var p = presses[trigger], !p.consumed, !p.native, let action = p.actions[.hold] else { return }
        p.consumed = true
        p.holdTimer = nil
        presses[trigger] = p
        flushPendingClick(trigger)
        env.perform(action)
        updateDragTracking()
    }

    private(set) var tracking = false
    private func updateDragTracking() {
        let want = presses.values.contains { !$0.consumed && !$0.native && $0.hasDrag }
        if want != tracking {
            tracking = want
            onDragTrackingChange?(want)
        }
    }

    /// O dispositivo sumiu com o botão apertado: esquece o aperto sem disparar nada.
    func cancel(_ trigger: Trigger) {
        presses.removeValue(forKey: trigger)?.holdTimer?.cancel()
        pendingClick.removeValue(forKey: trigger)?.work.cancel()
        passthroughOnRelease[trigger] = nil
        learnedAndHeld.remove(trigger)
        updateDragTracking()
    }

    /// Cancela ações, mantendo o pareamento dos cliques nativos até a soltura.
    func reset() {
        for (trigger, press) in presses {
            press.holdTimer?.cancel()
            // Aperto engolido: a soltura também precisa ser engolida. Arraste nativo já foi entregue.
            if !trigger.isHID && !press.native { learnedAndHeld.insert(trigger) }
        }
        pendingClick.values.forEach { $0.work.cancel() }
        presses = [:]
        pendingClick = [:]
        passthroughOnRelease = [:]
        updateDragTracking()
    }

    /// Esquece tudo, inclusive o pareamento (o Mac vai dormir: as solturas não chegam mais).
    func forgetAll() {
        reset()
        learnedAndHeld.removeAll()
    }

    func clearNativePresses() {
        learnedAndHeld = learnedAndHeld.filter(\.isHID)
    }
}
