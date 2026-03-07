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

    @Dependency(\.pointsDataStore) private var pointsDataStore
    @Dependency(\.pointTagsDataStore) private var pointTagsDataStore
    @Dependency(\.entriesDataStore) private var entriesDataStore

    @FetchAll(Tag.order(by: \.name)) private var tags
    @FetchAll(PointTag.all) private var pointTags
    @FetchAll(Entry.order(by: \.sortOrder)) private var allEntries
    @FetchAll(NotificationConfig.all) private var notificationConfigs

    private let mode: Mode

    @State private var id: UUID
    @State private var name: String
    @State private var memo: String
    @State private var latitude: Double
    @State private var longitude: Double
    @State private var createdAt: Date

    @State private var selectedTagIds: Set<UUID> = []
    @State private var entryTitles: [String] = []
    @State private var newEntryTitle: String = ""

    @State private var isEditing: Bool
    @State private var editSnapshot: Snapshot?
    @State private var didLoadFromDB = false

    init(mode: Mode) {
        self.mode = mode

        switch mode {
        case let .create(coordinate, suggestedName):
            _id = State(initialValue: UUID())
            _name = State(initialValue: suggestedName ?? "")
            _memo = State(initialValue: "")
            _latitude = State(initialValue: coordinate.latitude)
            _longitude = State(initialValue: coordinate.longitude)
            _createdAt = State(initialValue: .now)
            _isEditing = State(initialValue: true)
            _editSnapshot = State(initialValue: nil)

        case let .edit(point):
            _id = State(initialValue: point.id)
            _name = State(initialValue: point.name)
            _memo = State(initialValue: point.description)
            _latitude = State(initialValue: point.latitude)
            _longitude = State(initialValue: point.longitude)
            _createdAt = State(initialValue: point.createdAt)
            _isEditing = State(initialValue: false)
            _editSnapshot = State(initialValue: nil)
        }
    }

    private var currentPointId: UUID? {
        if case .edit(let point) = mode { return point.id }
        return nil
    }

    private var pointNotificationConfigs: [NotificationConfig] {
        guard let currentPointId else { return [] }
        return notificationConfigs.filter { $0.pointId == currentPointId }
    }

    private var selectedTags: [Tag] {
        tags.filter { selectedTagIds.contains($0.id) }
    }

    private var isCreateMode: Bool {
        if case .create = mode { return true }
        return false
    }

    var body: some View {
        Form {
            Section {
                if isEditing {
                    TextField("名前", text: $name)
                } else {
                    Text(name)
                        .font(.title3.weight(.semibold))
                }

                if isEditing || !memo.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    if isEditing {
                        TextField("メモ", text: $memo, axis: .vertical)
                            .lineLimit(3...8)
                    } else {
                        Text(memo)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            if isEditing || !selectedTags.isEmpty || tags.isEmpty {
                Section("タグ") {
                    if tags.isEmpty {
                        Text("タグがありません。設定から追加してください。")
                            .foregroundStyle(.secondary)
                    } else if isEditing {
                        TagPickerView(allTags: tags, selectedTagIds: $selectedTagIds)
                    } else if !selectedTags.isEmpty {
                        FlowLayout(alignment: .leading, spacing: 8) {
                            ForEach(selectedTags) { tag in
                                let bg = Color(hex: tag.colorHex) ?? Color.gray.opacity(0.2)
                                let fg: Color = (Color.isLightHex(tag.colorHex) ?? true) ? .black : .white
                                Text(tag.name)
                                    .font(.footnote)
                                    .foregroundStyle(fg)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(bg)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(.quaternary, lineWidth: 1))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }

            if isEditing || !entryTitles.isEmpty {
                Section("買うもの・やること") {
                    ForEach(Array(entryTitles.enumerated()), id: \.offset) { index, title in
                        HStack {
                            Text(title)
                            Spacer()
                            if isEditing {
                                Button("削除", systemImage: "trash", role: .destructive) {
                                    entryTitles.remove(at: index)
                                }
                                .labelStyle(.iconOnly)
                                .buttonStyle(.borderless)
                            }
                        }
                    }

                    if isEditing {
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
                }
            }

            if let currentPointId, (isEditing || !pointNotificationConfigs.isEmpty) {
                Section {
                    if pointNotificationConfigs.isEmpty {
                        Text("通知はまだありません")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(pointNotificationConfigs) { config in
                            NavigationLink {
                                NotificationEditorScreen(
                                    mode: .edit(notificationId: config.id),
                                    onRequestOpenNotifications: {}
                                )
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(config.description.isEmpty ? "メモなし" : config.description)
                                    Text(config.alertTypeValue.localizedTitle)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                } header: {
                    HStack {
                        Text("通知")
                        Spacer()
                        if !isEditing {
                            NavigationLink {
                                NotificationEditorScreen(
                                    mode: .create(initialPointId: currentPointId),
                                    onRequestOpenNotifications: {}
                                )
                            } label: {
                                Image(systemName: "plus")
                            }
                        }
                    }
                }
            }

            Section("位置") {
                Text("緯度: \(latitude)")
                Text("経度: \(longitude)")
            }
        }
        .navigationTitle(isCreateMode ? "地点追加" : "地点")
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                if isCreateMode || isEditing {
                    Button("キャンセル", systemImage: "xmark") { cancel() }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                if isEditing {
                    Button("保存") { save() }
                        .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        .buttonStyle(.glassProminent)
                } else {
                    Button("編集") { beginEditing() }
                        .buttonStyle(.glass)
                }
            }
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
            if isCreateMode {
                dismiss()
            } else {
                isEditing = false
                editSnapshot = nil
            }
        } catch {
            assertionFailure("保存に失敗: \(error)")
        }
    }

    private func beginEditing() {
        editSnapshot = Snapshot(
            name: name,
            memo: memo,
            selectedTagIds: selectedTagIds,
            entryTitles: entryTitles
        )
        isEditing = true
    }

    private func cancel() {
        if isCreateMode {
            dismiss()
            return
        }
        if let snapshot = editSnapshot {
            name = snapshot.name
            memo = snapshot.memo
            selectedTagIds = snapshot.selectedTagIds
            entryTitles = snapshot.entryTitles
            newEntryTitle = ""
        }
        editSnapshot = nil
        isEditing = false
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

private struct Snapshot: Equatable, Sendable {
    var name: String
    var memo: String
    var selectedTagIds: Set<UUID>
    var entryTitles: [String]
}
