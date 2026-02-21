import CoreLocation
import Dependencies
import SQLiteData
import SwiftUI

struct PointEditorScreen: View {
    enum Mode {
        case create(coordinate: CLLocationCoordinate2D, suggestedName: String?)
        case edit(Point)
    }

    @Environment(\.dismiss) private var dismiss
    @Environment(NotificationLimitCoordinator.self) private var limitCoordinator

    @Dependency(\.pointsDataStore) private var pointsDataStore
    @Dependency(\.notificationConfigsDataStore) private var notificationConfigsDataStore
    @Dependency(\.pointTagsDataStore) private var pointTagsDataStore
    @Dependency(\.entriesDataStore) private var entriesDataStore

    @FetchAll(Tag.order(by: \.name)) private var tags
    @FetchAll(PointTag.all) private var pointTags
    @FetchAll(Entry.order(by: \.sortOrder)) private var allEntries

    private let mode: Mode
    private let onRequestOpenNotifications: () -> Void

    @State private var id: UUID
    @State private var name: String
    @State private var memo: String
    @State private var latitude: Double
    @State private var longitude: Double
    @State private var createdAt: Date

    @State private var selectedTagIds: Set<UUID> = []
    @State private var entryTitles: [String] = []
    @State private var newEntryTitle: String = ""

    @State private var notificationEnabled: Bool
    @State private var notificationMemo: String
    @State private var notificationAlertType: NotificationAlertType
    @State private var isShowingNotificationLimitAlert = false
    @State private var didLoadFromDB = false

    init(mode: Mode, onRequestOpenNotifications: @escaping () -> Void) {
        self.mode = mode
        self.onRequestOpenNotifications = onRequestOpenNotifications

        switch mode {
        case let .create(coordinate, suggestedName):
            _id = State(initialValue: UUID())
            _name = State(initialValue: suggestedName ?? "")
            _memo = State(initialValue: "")
            _latitude = State(initialValue: coordinate.latitude)
            _longitude = State(initialValue: coordinate.longitude)
            _createdAt = State(initialValue: .now)
            _notificationEnabled = State(initialValue: false)
            _notificationMemo = State(initialValue: "")
            _notificationAlertType = State(initialValue: .repeatAlert)

        case let .edit(point):
            _id = State(initialValue: point.id)
            _name = State(initialValue: point.name)
            _memo = State(initialValue: point.description)
            _latitude = State(initialValue: point.latitude)
            _longitude = State(initialValue: point.longitude)
            _createdAt = State(initialValue: point.createdAt)
            if let config = FetchOne(NotificationConfig.find(point.id)).wrappedValue {
                _notificationEnabled = State(initialValue: config.isEnabled)
                _notificationMemo = State(initialValue: config.description)
                _notificationAlertType = State(initialValue: config.alertTypeValue)
            } else {
                _notificationEnabled = State(initialValue: false)
                _notificationMemo = State(initialValue: "")
                _notificationAlertType = State(initialValue: .repeatAlert)
            }

        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前", text: $name)
                    TextField("メモ", text: $memo, axis: .vertical)
                        .lineLimit(3...8)
                }
                
                Section("タグ") {
                    if tags.isEmpty {
                        Text("タグがありません。設定から追加してください。")
                            .foregroundStyle(.secondary)
                    } else {
                        TagPickerView(allTags: tags, selectedTagIds: $selectedTagIds)
                    }
                }

                Section("買うもの・やること") {
                    ForEach(Array(entryTitles.enumerated()), id: \.offset) { index, title in
                        HStack {
                            Text(title)
                            Spacer()
                            Button("削除", systemImage: "trash", role: .destructive) {
                                entryTitles.remove(at: index)
                            }
                            .labelStyle(.iconOnly)
                            .buttonStyle(.borderless)
                            
                        }
                    }

                    HStack {
                        TextField("内容を入力", text: $newEntryTitle)
                        Button("追加") {
                            let t = newEntryTitle.trimmingCharacters(in: .whitespacesAndNewlines)
                            guard !t.isEmpty else { return }
                            entryTitles.append(t)
                            newEntryTitle = ""
                        }
                        .buttonStyle(.bordered)
                        .disabled(newEntryTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }

                Section("通知") {
                    Toggle("ON", isOn: $notificationEnabled)
                    Picker("タイプ", selection: $notificationAlertType) {
                        ForEach(NotificationAlertType.allCases, id: \.self) { type in
                            Text(type.localizedTitle).tag(type)
                        }
                    }
                    TextField("通知メモ", text: $notificationMemo, axis: .vertical)
                        .lineLimit(2...6)
                }

                Section("位置") {
                    Text("緯度: \(latitude)")
                    Text("経度: \(longitude)")
                }
            }
            .navigationTitle("地点")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル", systemImage: "xmark") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .buttonStyle(.glassProminent)
                }
                
            }
            .alert("通知の上限に達しました", isPresented: $isShowingNotificationLimitAlert) {
                Button("キャンセル", systemImage: "xmark", role: .cancel) {
                    notificationEnabled = false
                }
                Button("手動（通知画面へ）") {
                    limitCoordinator.mode = .manualFreeSlot(pendingEnablePointId: id)
                    onRequestOpenNotifications()
                    dismiss()
                }
                Button("自動（古いものをOFF）", role: .destructive) {
                    enableWithAutoReplacement()
                }
            } message: {
                Text("通知ONにできる地点は最大\(AppDefaults.maxActiveNotifications)件です。")
            }
            .onAppear {
                loadFromDBIfNeeded()
            }
            .onChange(of: pointTags.count) { _, _ in
                loadFromDBIfNeeded()
            }
            .onChange(of: allEntries.count) { _, _ in
                loadFromDBIfNeeded()
            }
        }
    }

    private func loadFromDBIfNeeded() {
        guard !didLoadFromDB else { return }
        didLoadFromDB = true

        selectedTagIds = Set(pointTags.filter { $0.pointId == id }.map(\.tagId))
        entryTitles = allEntries
            .filter { $0.pointId == id }
            .sorted(by: { $0.sortOrder < $1.sortOrder })
            .map(\.title)
    }

    private func save() {
        let point = Point(
            id: id,
            name: name,
            description: memo,
            latitude: latitude,
            longitude: longitude,
            createdAt: createdAt,
            updatedAt: .now
        )

        do {
            try pointsDataStore.upsert(point)
            try pointTagsDataStore.replaceAll(id, selectedTagIds)
            try entriesDataStore.replaceAll(id, entryTitles)

            try notificationConfigsDataStore.setDescription(id, notificationMemo)
            try notificationConfigsDataStore.setAlertType(id, notificationAlertType)
            let resolution = try notificationConfigsDataStore.setEnabled(id, notificationEnabled, .manual)

            switch resolution {
            case .enabled, .alreadyEnabled, .autoReplaced:
                dismiss()
            case .needsManual:
                isShowingNotificationLimitAlert = true
            }
        } catch {
            assertionFailure("保存に失敗: \(error)")
        }
    }

    private func enableWithAutoReplacement() {
        do {
            try notificationConfigsDataStore.setDescription(id, notificationMemo)
            _ = try notificationConfigsDataStore.setEnabled(id, true, .autoOldest)
            dismiss()
        } catch {
            assertionFailure("自動切り替えに失敗: \(error)")
        }
    }
}

extension PointEditorScreen.Mode: Identifiable {
    var id: String {
        switch self {
        case .create(let coordinate, let suggestedName):
            return "create:\(coordinate.latitude),\(coordinate.longitude):\(String(describing: suggestedName))"
        case .edit(let point):
            return "edit:\(point.id)"
        }
    }
}
