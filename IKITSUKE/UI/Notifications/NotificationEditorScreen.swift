import Dependencies
import SQLiteData
import SwiftUI

struct NotificationEditorScreen: View {
    enum Mode {
        case create(initialPointId: UUID?)
        case edit(notificationId: UUID)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(NotificationLimitCoordinator.self) private var limitCoordinator
    @Dependency(\.notificationConfigsDataStore) private var notificationConfigsDataStore

    @FetchAll(Point.order(by: \.name)) private var points

    private let mode: Mode
    private let onRequestOpenNotifications: () -> Void

    @State private var notificationId: UUID
    @State private var selectedPointId: UUID?
    @State private var isEnabled: Bool
    @State private var description: String
    @State private var alertType: NotificationAlertType
    @State private var isShowingLimitAlert = false
    @State private var didLoad = false

    init(mode: Mode, onRequestOpenNotifications: @escaping () -> Void) {
        self.mode = mode
        self.onRequestOpenNotifications = onRequestOpenNotifications

        switch mode {
        case let .create(initialPointId):
            _notificationId = State(initialValue: UUID())
            _selectedPointId = State(initialValue: initialPointId)
            _isEnabled = State(initialValue: false)
            _description = State(initialValue: "")
            _alertType = State(initialValue: .repeatAlert)
        case let .edit(notificationId):
            _notificationId = State(initialValue: notificationId)
            _selectedPointId = State(initialValue: nil)
            _isEnabled = State(initialValue: false)
            _description = State(initialValue: "")
            _alertType = State(initialValue: .repeatAlert)
        }
    }

    var body: some View {
        Form {
            Section("地点") {
                Picker("地点", selection: $selectedPointId) {
                    Text("未選択").tag(UUID?.none)
                    ForEach(points) { point in
                        Text(point.name).tag(Optional(point.id))
                    }
                }
                .disabled(isEditing)
            }

            Section("通知") {
                Toggle("ON", isOn: $isEnabled)
                Picker("タイプ", selection: $alertType) {
                    ForEach(NotificationAlertType.allCases, id: \.self) { type in
                        Text(type.localizedTitle).tag(type)
                    }
                }
                TextField("通知メモ", text: $description, axis: .vertical)
                    .lineLimit(2...6)
            }
        }
        .navigationTitle(isEditing ? "通知編集" : "通知作成")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") { save() }
                    .disabled(selectedPointId == nil)
            }
        }
        .alert("通知の上限に達しました", isPresented: $isShowingLimitAlert) {
            Button("キャンセル", role: .cancel) {}
            Button("手動（通知画面へ）") {
                limitCoordinator.mode = .manualFreeSlot(pendingEnableNotificationId: notificationId)
                onRequestOpenNotifications()
            }
            Button("自動（古いものをOFF）", role: .destructive) {
                enableWithAutoReplacement()
            }
        } message: {
            Text("通知ONにできる通知は最大\(AppDefaults.maxActiveNotifications)件です。")
        }
        .onAppear {
            loadIfNeeded()
        }
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private func loadIfNeeded() {
        guard !didLoad else { return }
        didLoad = true
        guard case .edit(let targetId) = mode else { return }
        do {
            if let config = try notificationConfigsDataStore.fetch(targetId) {
                notificationId = config.id
                selectedPointId = config.pointId
                isEnabled = config.isEnabled
                description = config.description
                alertType = config.alertTypeValue
            }
        } catch {
            assertionFailure("通知取得に失敗: \(error)")
        }
    }

    private func save() {
        guard let selectedPointId else { return }
        let config = NotificationConfig(
            id: notificationId,
            pointId: selectedPointId,
            isEnabled: false,
            description: description,
            alertType: alertType
        )

        do {
            try notificationConfigsDataStore.upsert(config)
            let resolution = try notificationConfigsDataStore.setEnabled(config.id, isEnabled, .manual)
            switch resolution {
            case .enabled, .alreadyEnabled:
                dismiss()
            case .autoReplaced:
                dismiss()
            case .needsManual:
                isShowingLimitAlert = true
            }
        } catch {
            assertionFailure("通知保存に失敗: \(error)")
        }
    }

    private func enableWithAutoReplacement() {
        do {
            let resolution = try notificationConfigsDataStore.setEnabled(notificationId, true, .autoOldest)
            if case .needsManual = resolution {
                return
            }
            dismiss()
        } catch {
            assertionFailure("通知有効化に失敗: \(error)")
        }
    }
}
