import CoreLocation
import Dependencies
import Foundation
import SQLiteData
import UserNotifications

struct LocationServiceClient: Sendable {
    var start: @Sendable () async -> Void
    var refreshMonitoredRegions: @Sendable () async -> Void
}

extension LocationServiceClient: DependencyKey {
    static let liveValue: LocationServiceClient = {
        let service = LocationService()
        return LocationServiceClient(
            start: { await service.start() },
            refreshMonitoredRegions: { await service.refreshMonitoredRegions() }
        )
    }()

    static let testValue = LocationServiceClient(
        start: {},
        refreshMonitoredRegions: {}
    )
}

extension DependencyValues {
    var locationService: LocationServiceClient {
        get { self[LocationServiceClient.self] }
        set { self[LocationServiceClient.self] = newValue }
    }
}

extension Notification.Name {
    static let ikitsukeDidOpenPointFromNotification = Notification.Name("ikitsuke.didOpenPointFromNotification")
}

private struct GeofenceRegion: Sendable {
    var pointId: UUID
    var latitude: Double
    var longitude: Double
    var radiusMeters: Double
}

actor LocationService {
    @Dependency(\.defaultDatabase) private var database
    @Dependency(\.appSettings) private var appSettings
    @Dependency(\.notificationConfigsDataStore) private var notificationConfigsDataStore

    private let bridge: Bridge
    private var lastExitLocationByPointId: [UUID: CLLocation] = [:]

    init() {
        let bridge = Bridge()
        self.bridge = bridge
        bridge.onDidEnterRegion = { pointId in
            Task { await self.handleEnterRegion(pointId: pointId) }
        }
        bridge.onDidExitRegion = { pointId, currentLocation in
            Task { await self.handleExitRegion(pointId: pointId, currentLocation: currentLocation) }
        }
        bridge.onDidOpenNotification = { pointId in
            Task { await self.handleOpenedNotification(pointId: pointId) }
        }
    }

    func start() async {
        await bridge.configureIfNeeded()
        await requestPermissionsIfNeeded()
        await refreshMonitoredRegions()
    }

    func refreshMonitoredRegions() async {
        do {
            let points = try await database.read { db in
                try Point.all.fetchAll(db)
            }
            let pointById = Dictionary(uniqueKeysWithValues: points.map { ($0.id, $0) })
            let enabledConfigs = try notificationConfigsDataStore.fetchEnabled()
            let notificationRadiusMeters = max(50, appSettings.notificationRadiusMeters())

            let enabledPointIds = Set(enabledConfigs.map(\.pointId))
            let regions: [GeofenceRegion] = enabledPointIds.compactMap { pointId in
                guard let point = pointById[pointId] else { return nil }
                return GeofenceRegion(
                    pointId: point.id,
                    latitude: point.latitude,
                    longitude: point.longitude,
                    radiusMeters: notificationRadiusMeters
                )
            }

            await bridge.syncRegions(regions)
        } catch {
            assertionFailure("Failed to sync regions: \(error)")
        }
    }

    private func requestPermissionsIfNeeded() async {
        let authorizationStatus = await bridge.locationAuthorizationStatus()
        if authorizationStatus == .notDetermined {
            await bridge.requestWhenInUseAuthorization()
        }
        await bridge.requestNotificationAuthorization()
    }

    private func handleExitRegion(pointId: UUID, currentLocation: CLLocation?) {
        guard let currentLocation else { return }
        lastExitLocationByPointId[pointId] = currentLocation
    }

    private func handleEnterRegion(pointId: UUID) async {
        do {
            let configs = try notificationConfigsDataStore.fetchByPoint(pointId).filter(\.isEnabled)
            guard !configs.isEmpty else { return }

            guard let point = try await database.read({ db in
                try Point.find(pointId).fetchOne(db)
            }) else { return }

            let reenterIntervalSeconds = appSettings.reenterIntervalSeconds()
            let reenterMinDistanceMeters = appSettings.reenterMinDistanceMeters()
            let now = Date()

            for var config in configs {
                if config.alertTypeValue == .oneTime, config.lastFiredAt != nil {
                    continue
                }

                if let lastFiredAt = config.lastFiredAt {
                    let intervalOK = now.timeIntervalSince(lastFiredAt) >= reenterIntervalSeconds
                    guard intervalOK else { continue }

                    guard let exitLocation = lastExitLocationByPointId[pointId] else { continue }
                    let pointLocation = CLLocation(latitude: point.latitude, longitude: point.longitude)
                    let distance = pointLocation.distance(from: exitLocation)
                    guard distance >= reenterMinDistanceMeters else { continue }
                }

                await bridge.scheduleImmediateNotification(
                    pointId: point.id,
                    pointName: point.name,
                    memo: config.description
                )

                config.lastFiredAt = now
                try notificationConfigsDataStore.upsert(config)

                switch config.alertTypeValue {
                case .repeatAlert:
                    break
                case .snooze:
                    await bridge.scheduleSnoozeNotification(
                        pointId: point.id,
                        pointName: point.name,
                        memo: config.description,
                        after: max(60, appSettings.snoozeIntervalSeconds())
                    )
                case .oneTime:
                    try notificationConfigsDataStore.disable(config.id)
                }
            }
        } catch {
            assertionFailure("Failed to handle enter region: \(error)")
        }
    }

    private func handleOpenedNotification(pointId: UUID) async {
        await MainActor.run {
            NotificationCenter.default.post(
                name: .ikitsukeDidOpenPointFromNotification,
                object: pointId
            )
        }
    }
}

private final class Bridge: NSObject, CLLocationManagerDelegate, UNUserNotificationCenterDelegate {
    var onDidEnterRegion: (@Sendable (UUID) -> Void)?
    var onDidExitRegion: (@Sendable (UUID, CLLocation?) -> Void)?
    var onDidOpenNotification: (@Sendable (UUID) -> Void)?

    private let locationManager = CLLocationManager()
    private let notificationCenter = UNUserNotificationCenter.current()
    private var isConfigured = false

    func configureIfNeeded() {
        guard !isConfigured else { return }
        isConfigured = true

        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        notificationCenter.delegate = self
    }

    func locationAuthorizationStatus() -> CLAuthorizationStatus {
        locationManager.authorizationStatus
    }

    func requestWhenInUseAuthorization() {
        locationManager.requestWhenInUseAuthorization()
    }

    func requestNotificationAuthorization() async {
        _ = try? await notificationCenter.requestAuthorization(options: [.alert, .sound, .badge])
    }

    func syncRegions(_ targetRegions: [GeofenceRegion]) {
        let targetByIdentifier = Dictionary(uniqueKeysWithValues: targetRegions.map { ($0.pointId.uuidString, $0) })
        let monitoredByIdentifier = Dictionary(uniqueKeysWithValues: locationManager.monitoredRegions.map { ($0.identifier, $0) })

        for monitoredRegion in locationManager.monitoredRegions where targetByIdentifier[monitoredRegion.identifier] == nil {
            locationManager.stopMonitoring(for: monitoredRegion)
        }

        for (identifier, targetRegion) in targetByIdentifier where monitoredByIdentifier[identifier] == nil {
            let center = CLLocationCoordinate2D(latitude: targetRegion.latitude, longitude: targetRegion.longitude)
            let region = CLCircularRegion(
                center: center,
                radius: targetRegion.radiusMeters,
                identifier: identifier
            )
            region.notifyOnEntry = true
            region.notifyOnExit = true
            locationManager.startMonitoring(for: region)
        }
    }

    func stopMonitoring(_ pointId: UUID) {
        guard let region = locationManager.monitoredRegions.first(where: { $0.identifier == pointId.uuidString }) else {
            return
        }
        locationManager.stopMonitoring(for: region)
    }

    func scheduleImmediateNotification(pointId: UUID, pointName: String, memo: String) async {
        let content = notificationContent(pointId: pointId, pointName: pointName, memo: memo)
        let request = UNNotificationRequest(
            identifier: "point.enter.\(pointId.uuidString).\(Date().timeIntervalSince1970)",
            content: content,
            trigger: nil
        )
        try? await notificationCenter.add(request)
    }

    func scheduleSnoozeNotification(pointId: UUID, pointName: String, memo: String, after: TimeInterval) async {
        let content = notificationContent(pointId: pointId, pointName: pointName, memo: memo)
        content.subtitle = "スヌーズ"
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: after, repeats: false)
        let request = UNNotificationRequest(
            identifier: "point.snooze.\(pointId.uuidString).\(Date().timeIntervalSince1970)",
            content: content,
            trigger: trigger
        )
        try? await notificationCenter.add(request)
    }

    private func notificationContent(pointId: UUID, pointName: String, memo: String) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = pointName
        content.body = memo.isEmpty ? "登録地点の近くに到着しました。" : memo
        content.sound = .default
        content.userInfo = ["pointId": pointId.uuidString]
        return content
    }

    func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard let pointId = UUID(uuidString: region.identifier) else { return }
        onDidEnterRegion?(pointId)
    }

    func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        guard let pointId = UUID(uuidString: region.identifier) else { return }
        onDidExitRegion?(pointId, manager.location)
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard let pointIdString = response.notification.request.content.userInfo["pointId"] as? String,
              let pointId = UUID(uuidString: pointIdString)
        else { return }
        onDidOpenNotification?(pointId)
    }
}
