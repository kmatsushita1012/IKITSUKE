import Dependencies
import SwiftUI

struct TagEditScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Dependency(\.tagsDataStore) private var tagsDataStore

    @State private var id: UUID
    @State private var name: String
    @State private var color: Color

    init(tag: Tag?) {
        let tag = tag ?? Tag(name: "", colorHex: "#000000")
        _id = State(initialValue: tag.id)
        _name = State(initialValue: tag.name)
        _color = State(initialValue: Color(hex: tag.colorHex) ?? .black)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("名前", text: $name)
                    ColorPicker("色", selection: $color, supportsOpacity: false)
                }
            }
            .navigationTitle("タグ編集")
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
        }
    }

    private func save() {
        let colorHex = color.hexRGB() ?? "#000000"
        let tag = Tag(id: id, name: name, colorHex: colorHex)
        do {
            try tagsDataStore.upsert(tag)
            dismiss()
        } catch {
            assertionFailure("タグ保存に失敗: \(error)")
        }
    }
}

