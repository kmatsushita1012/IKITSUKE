import CoreLocation
import Dependencies
import SQLiteData
import SwiftUI

struct RootView: View {
    @Dependency(\.locationService) private var locationService
    @FetchAll(Point.all) private var points
    @FetchAll(NotificationConfig.all) private var notificationConfigs

    @AppStorage(AppDefaults.UserDefaultsKey.notificationRadiusMeters)
    private var notificationRadiusMeters: Double = AppDefaults.defaultNotificationRadiusMeters

    @State private var limitCoordinator = NotificationLimitCoordinator()
    @State private var path: [AppRoute] = []

    private var pointRegionSignature: [String] {
        points
            .sorted(by: { $0.id.uuidString < $1.id.uuidString })
            .map { "\($0.id.uuidString):\($0.latitude):\($0.longitude)" }
    }

    private var enabledNotificationSignature: [String] {
        notificationConfigs
            .sorted(by: { $0.id.uuidString < $1.id.uuidString })
            .map { "\($0.id.uuidString):\($0.pointId.uuidString):\($0.isEnabled)" }
    }

    var body: some View {
        NavigationStack(path: $path) {
            MapScreen(path: $path)
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .notifications:
                        NotificationsScreen(path: $path)
                    case .settings:
                        SettingsScreen()
                    case let .createNotification(pointId):
                        NotificationEditorScreen(
                            mode: .create(initialPointId: pointId),
                            onRequestOpenNotifications: { path = [.notifications] }
                        )
                    case let .editNotification(notificationId):
                        NotificationEditorScreen(
                            mode: .edit(notificationId: notificationId),
                            onRequestOpenNotifications: { path = [.notifications] }
                        )
                    case let .createPoint(latitude, longitude, suggestedName):
                        PointEditorScreen(
                            mode: .create(
                                coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                                suggestedName: suggestedName
                            )
                        )
                    case let .editPoint(pointId):
                        if let point = points.first(where: { $0.id == pointId }) {
                            PointEditorScreen(mode: .edit(point))
                        } else {
                            Text("地点が見つかりません")
                        }
                    }
                }
        }
        .environment(limitCoordinator)
        .task {
            await locationService.start()
        }
        .onChange(of: pointRegionSignature) { _, _ in
            Task { await locationService.refreshMonitoredRegions() }
        }
        .onChange(of: enabledNotificationSignature) { _, _ in
            Task { await locationService.refreshMonitoredRegions() }
        }
        .onChange(of: notificationRadiusMeters) { _, _ in
            Task { await locationService.refreshMonitoredRegions() }
        }
    }
}
