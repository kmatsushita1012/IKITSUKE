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
    let id: UUID
    var pointId: UUID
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
        id: UUID = UUID(),
        pointId: UUID,
        isEnabled: Bool = false,
        description: String = "",
        alertType: NotificationAlertType = .repeatAlert,
        lastEnabledAt: Date? = nil,
        lastFiredAt: Date? = nil
    ) {
        self.id = id
        self.pointId = pointId
        self.isEnabled = isEnabled
        self.description = description
        self.alertType = alertType.rawValue
        self.lastEnabledAt = lastEnabledAt
        self.lastFiredAt = lastFiredAt
    }
}
