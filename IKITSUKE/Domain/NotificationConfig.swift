import Foundation
import SQLiteData

enum NotificationAlertType: String, Codable, CaseIterable, Sendable {
    case repeatAlert = "repeat"
    case snooze
    case oneTime = "oneTime"

    var localizedTitle: String {
        switch self {
        case .repeatAlert: "リピート"
        case .snooze: "スヌーズ"
        case .oneTime: "1回のみ"
        }
    }
}

@Table
struct NotificationConfig: Identifiable, Codable, Equatable, Sendable {
    /// Primary key. `id` is the `Point.id` (1:1).
    let id: UUID
    var isEnabled: Bool
    var description: String
    var alertType: String
    var lastEnabledAt: Date?
    var lastFiredAt: Date?

    var alertTypeValue: NotificationAlertType {
        get { NotificationAlertType(rawValue: alertType) ?? .repeatAlert }
        set { alertType = newValue.rawValue }
    }

    init(
        id: UUID,
        isEnabled: Bool = false,
        description: String = "",
        alertType: NotificationAlertType = .repeatAlert,
        lastEnabledAt: Date? = nil,
        lastFiredAt: Date? = nil
    ) {
        self.id = id
        self.isEnabled = isEnabled
        self.description = description
        self.alertType = alertType.rawValue
        self.lastEnabledAt = lastEnabledAt
        self.lastFiredAt = lastFiredAt
    }
}
