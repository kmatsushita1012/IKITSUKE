import Dependencies
import SQLiteData
import SwiftUI

struct TagListScreen: View {
    @Dependency(\.tagsDataStore) private var tagsDataStore
    @Dependency(\.purchases) private var purchases
    @FetchAll(Tag.order(by: \.name)) private var tags

    @State private var isPresentingEditor = false
    @State private var editingTag: Tag?

    var body: some View {
        List {
            Section {
                ForEach(tags) { tag in
                    Button {
                        editingTag = tag
                        isPresentingEditor = true
                    } label: {
                        HStack {
                            Text(tag.name)
                            Spacer()
                            if let color = Color(hex: tag.colorHex) {
                                Circle()
                                    .fill(color)
                                    .frame(width: 14, height: 14)
                                    .overlay(Circle().stroke(.quaternary, lineWidth: 1))
                            } else {
                                Text(tag.colorHex)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                    .tint(.primary)
                }
                .onDelete(perform: delete)
            } header: {
                Text("タグ一覧")
            } footer: {
                Text("デフォルトタグは Tag.defaults を初期投入し、ここで編集します。")
            }
        }
        .navigationTitle("タグ")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task {
                        if await purchases.canCreateCustomTags() {
                            editingTag = nil
                            isPresentingEditor = true
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $isPresentingEditor) {
            TagEditScreen(tag: editingTag)
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            let tag = tags[index]
            do {
                try tagsDataStore.delete(tag.id)
            } catch {
                assertionFailure("タグ削除に失敗: \(error)")
            }
        }
    }
}
