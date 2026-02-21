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
            .map { "\($0.id.uuidString):\($0.isEnabled)" }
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
