import Foundation

enum AppRoute: Hashable {
    case notifications
    case settings
    case createNotification(pointId: UUID?)
    case editNotification(notificationId: UUID)
    case createPoint(latitude: Double, longitude: Double, suggestedName: String?)
    case editPoint(pointId: UUID)
}
