import Dependencies
import Foundation

struct AppSettingsClient: Sendable {
    var notificationRadiusMeters: @Sendable () -> Double
    var setNotificationRadiusMeters: @Sendable (Double) -> Void

    var reenterIntervalSeconds: @Sendable () -> TimeInterval
    var setReenterIntervalSeconds: @Sendable (TimeInterval) -> Void

    var reenterMinDistanceMeters: @Sendable () -> Double
    var setReenterMinDistanceMeters: @Sendable (Double) -> Void

    var snoozeIntervalSeconds: @Sendable () -> TimeInterval
    var setSnoozeIntervalSeconds: @Sendable (TimeInterval) -> Void
}

extension AppSettingsClient: DependencyKey {
    static let liveValue: AppSettingsClient = {
        return AppSettingsClient(
            notificationRadiusMeters: { UserDefaults.standard.double(forKey: AppDefaults.UserDefaultsKey.notificationRadiusMeters) },
            setNotificationRadiusMeters: { UserDefaults.standard.set($0, forKey: AppDefaults.UserDefaultsKey.notificationRadiusMeters) },
            reenterIntervalSeconds: { UserDefaults.standard.double(forKey: AppDefaults.UserDefaultsKey.reenterIntervalSeconds) },
            setReenterIntervalSeconds: { UserDefaults.standard.set($0, forKey: AppDefaults.UserDefaultsKey.reenterIntervalSeconds) },
            reenterMinDistanceMeters: { UserDefaults.standard.double(forKey: AppDefaults.UserDefaultsKey.reenterMinDistanceMeters) },
            setReenterMinDistanceMeters: { UserDefaults.standard.set($0, forKey: AppDefaults.UserDefaultsKey.reenterMinDistanceMeters) },
            snoozeIntervalSeconds: { UserDefaults.standard.double(forKey: AppDefaults.UserDefaultsKey.snoozeIntervalSeconds) },
            setSnoozeIntervalSeconds: { UserDefaults.standard.set($0, forKey: AppDefaults.UserDefaultsKey.snoozeIntervalSeconds) }
        )
    }()

    static let testValue = AppSettingsClient(
        notificationRadiusMeters: { AppDefaults.defaultNotificationRadiusMeters },
        setNotificationRadiusMeters: { _ in },
        reenterIntervalSeconds: { AppDefaults.reenterIntervalSeconds },
        setReenterIntervalSeconds: { _ in },
        reenterMinDistanceMeters: { AppDefaults.reenterMinDistanceMeters },
        setReenterMinDistanceMeters: { _ in },
        snoozeIntervalSeconds: { AppDefaults.snoozeIntervalSeconds },
        setSnoozeIntervalSeconds: { _ in }
    )
}

extension DependencyValues {
    var appSettings: AppSettingsClient {
        get { self[AppSettingsClient.self] }
        set { self[AppSettingsClient.self] = newValue }
    }
}
