import Foundation

enum AppDefaults: Sendable {
    enum UserDefaultsKey: Sendable {
        static let notificationRadiusMeters = "settings.notificationRadiusMeters"
        static let reenterIntervalSeconds = "settings.reenterIntervalSeconds"
        static let reenterMinDistanceMeters = "settings.reenterMinDistanceMeters"
        static let snoozeIntervalSeconds = "settings.snoozeIntervalSeconds"
    }

    static let defaultNotificationRadiusMeters: Double = 100
    static let maxActiveNotifications = 20
    static let reenterIntervalSeconds: TimeInterval = 60 * 60
    static let reenterMinDistanceMeters: Double = 1_000
    static let snoozeIntervalSeconds: TimeInterval = 10 * 60
}
