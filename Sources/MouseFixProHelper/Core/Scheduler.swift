import Foundation

/// Um trabalho agendado que ainda pode ser cancelado.
protocol ScheduledWork: AnyObject {
    func cancel()
}

extension DispatchWorkItem: ScheduledWork {}

/// Agenda trabalhos de uma vez só (nada de timers repetidos). Separado para os testes
/// poderem avançar o relógio sem esperar.
protocol Scheduler {
    func schedule(after delay: TimeInterval, _ work: @escaping () -> Void) -> ScheduledWork
}

/// Agenda na main thread, onde mora todo o estado do Helper.
struct MainQueueScheduler: Scheduler {
    func schedule(after delay: TimeInterval, _ work: @escaping () -> Void) -> ScheduledWork {
        let item = DispatchWorkItem(block: work)
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
        return item
    }
}
