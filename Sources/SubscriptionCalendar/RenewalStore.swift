import Foundation
import Observation

/// Session storage for the demo. The host app supplies persistence separately.
@MainActor @Observable
final class RenewalStore {
    enum Failure: Error { case invalidEntry, missingEntry }
    private(set) var plans: [Renewal]
    let unavailable = false

    init(plans: [Renewal]) {
        self.plans = plans
    }

    func reload() {} // No backing file in this target.

    func add(_ plan: Renewal) throws {
        guard plan.valid, !plans.contains(where: { $0.id == plan.id }) else { throw Failure.invalidEntry }
        plans.append(plan)
    }

    func edit(_ plan: Renewal) throws {
        guard plan.valid else { throw Failure.invalidEntry }
        guard let index = plans.firstIndex(where: { $0.id == plan.id }) else { throw Failure.missingEntry }
        plans[index] = plan
    }

    func remove(_ id: UUID) throws {
        guard let index = plans.firstIndex(where: { $0.id == id }) else { throw Failure.missingEntry }
        plans.remove(at: index)
    }
}
