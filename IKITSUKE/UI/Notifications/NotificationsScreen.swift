import Dependencies
import SQLiteData
import SwiftUI

struct NotificationsScreen: View {
    @Environment(NotificationLimitCoordinator.self) private var limitCoordinator
    @Dependency(\.notificationConfigsDataStore) private var notificationConfigsDataStore

    @FetchAll(NotificationConfig.all) private var configs
    @FetchAll(Point.all) private var points

    @Binding var path: [AppRoute]

    var body: some View {
        let enabledConfigs = configs.filter(\.isEnabled)
        let pointNameById = Dictionary(uniqueKeysWithValues: points.map { ($0.id, $0.name) })

        List(enabledConfigs) { config in
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(pointNameById[config.id] ?? config.id.uuidString)
                    Text(config.description.isEmpty ? "メモなし" : config.description)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text("タイプ: \(config.alertTypeValue.localizedTitle)")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                Button("オフ", role: .destructive) {
                    disable(config.id)
                }
                .buttonStyle(.bordered)
            }
        }
        .navigationTitle("通知")
        .safeAreaInset(edge: .top) {
            if case .manualFreeSlot = limitCoordinator.mode {
                HStack {
                    Text("1件オフにして枠を空けてください")
                    Spacer()
                    Button("キャンセル", systemImage: "xmark") {
                        limitCoordinator.mode = .normal
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(.thinMaterial)
            }
        }
    }

    private func disable(_ pointId: UUID) {
        do {
            try notificationConfigsDataStore.disable(pointId)
            if case let .manualFreeSlot(pendingEnablePointId) = limitCoordinator.mode {
                let resolution = try notificationConfigsDataStore.setEnabled(pendingEnablePointId, true, .manual)
                if resolution == .enabled || resolution == .alreadyEnabled {
                    limitCoordinator.mode = .normal
                    path = []
                }
            }
        } catch {
            assertionFailure("Failed to disable: \(error)")
        }
    }
}
