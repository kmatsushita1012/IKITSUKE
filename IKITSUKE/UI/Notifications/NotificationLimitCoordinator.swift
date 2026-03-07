import Foundation
import Observation

@MainActor
@Observable
final class NotificationLimitCoordinator {
    enum Mode: Equatable {
        case normal
        case manualFreeSlot(pendingEnableNotificationId: UUID)
    }

    var mode: Mode = .normal
}
