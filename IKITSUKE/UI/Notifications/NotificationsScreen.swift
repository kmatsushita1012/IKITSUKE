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
        let sortedConfigs = configs.sorted {
            if $0.isEnabled != $1.isEnabled { return $0.isEnabled && !$1.isEnabled }
            return $0.id.uuidString < $1.id.uuidString
        }
        let pointNameById = Dictionary(uniqueKeysWithValues: points.map { ($0.id, $0.name) })

        List(sortedConfigs) { config in
            NavigationLink(value: AppRoute.editNotification(notificationId: config.id)) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(pointNameById[config.pointId] ?? config.pointId.uuidString)
                        Text(config.description.isEmpty ? "メモなし" : config.description)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Text("タイプ: \(config.alertTypeValue.localizedTitle)")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    Spacer()
                    Text(config.isEnabled ? "ON" : "OFF")
                        .font(.caption)
                        .foregroundStyle(config.isEnabled ? .green : .secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .swipeActions(edge: .trailing) {
                if config.isEnabled {
                    Button("オフ", role: .destructive) {
                        disable(config.id)
                    }
                } else {
                    Button("オン") {
                        enable(config.id)
                    }
                    .tint(.green)
                }
            }
        }
        .navigationTitle("通知")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    path.append(.createNotification(pointId: nil))
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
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

    private func disable(_ notificationId: UUID) {
        do {
            try notificationConfigsDataStore.disable(notificationId)
            if case let .manualFreeSlot(pendingEnableNotificationId) = limitCoordinator.mode {
                let resolution = try notificationConfigsDataStore.setEnabled(pendingEnableNotificationId, true, .manual)
                if resolution == .enabled || resolution == .alreadyEnabled {
                    limitCoordinator.mode = .normal
                    path = []
                }
            }
        } catch {
            assertionFailure("Failed to disable: \(error)")
        }
    }

    private func enable(_ notificationId: UUID) {
        do {
            let resolution = try notificationConfigsDataStore.setEnabled(notificationId, true, .manual)
            if case .needsManual = resolution {
                limitCoordinator.mode = .manualFreeSlot(pendingEnableNotificationId: notificationId)
            }
        } catch {
            assertionFailure("Failed to enable: \(error)")
        }
    }
}
