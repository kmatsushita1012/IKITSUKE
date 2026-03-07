import SQLiteData
import SwiftUI

struct PointSearchSheet: View {
    var points: [Point]
    var entries: [Entry]
    var tags: [Tag]

    @Binding var selectedTagId: UUID?
    @Binding var query: String
    @Binding var detent: PresentationDetent

    var collapsedDetent: PresentationDetent = .height(120)

    private var entriesByPointId: [UUID: [Entry]] {
        Dictionary(grouping: entries, by: \.pointId)
    }

    private var isExpanded: Bool {
        detent != collapsedDetent
    }

    private var selectedTag: Tag? {
        guard let selectedTagId else { return nil }
        return tags.first(where: { $0.id == selectedTagId })
    }

    private var tagLabelText: String {
        if selectedTagId == nil { return "すべて" }
        return truncate(selectedTag?.name ?? "タグ", maxCharacters: 5)
    }

    private var tagBackground: Color {
        guard let tag = selectedTag, let color = Color(hex: tag.colorHex) else {
            return Color.gray.opacity(0.2)
        }
        return color
    }

    private var tagForeground: Color {
        guard let tag = selectedTag else { return .primary }
        let isLight = Color.isLightHex(tag.colorHex) ?? true
        return isLight ? .black : .white
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                PointSearchControls(
                    tags: tags,
                    selectedTagId: $selectedTagId,
                    query: $query
                )
                .padding(.horizontal, 16)
                .padding(.top, 8)

                if isExpanded {
                    List(points) { point in
                        NavigationLink {
                            PointEditorScreen(mode: .edit(point))
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(point.name)
                                if let first = entriesByPointId[point.id]?.first?.title, !first.isEmpty {
                                    Text(first)
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                } else {
                    Text("\(points.count)件")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
            }
        }
    }

    private func truncate(_ text: String, maxCharacters: Int) -> String {
        guard text.count > maxCharacters else { return text }
        return String(text.prefix(maxCharacters)) + "..."
    }
}

private struct PointSearchControls: View {
    var tags: [Tag]
    @Binding var selectedTagId: UUID?
    @Binding var query: String

    private var selectedTag: Tag? {
        guard let selectedTagId else { return nil }
        return tags.first(where: { $0.id == selectedTagId })
    }

    private var tagLabelText: String {
        if selectedTagId == nil { return "すべて" }
        return truncate(selectedTag?.name ?? "タグ", maxCharacters: 5)
    }

    private var tagBackground: Color {
        guard let tag = selectedTag, let color = Color(hex: tag.colorHex) else {
            return Color.gray.opacity(0.2)
        }
        return color
    }

    private var tagForeground: Color {
        guard let tag = selectedTag else { return .primary }
        let isLight = Color.isLightHex(tag.colorHex) ?? true
        return isLight ? .black : .white
    }

    var body: some View {
        HStack(spacing: 10) {
            Menu {
                Button("すべて") { selectedTagId = nil }
                ForEach(tags) { tag in
                    Button(tag.name) { selectedTagId = tag.id }
                }
            } label: {
                Text(tagLabelText)
                    .font(.subheadline)
                    .foregroundStyle(tagForeground)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(tagBackground)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .frame(alignment: .leading)

            SearchField(text: $query, placeholder: "地点名・買うもの/やること")
            
        }
    }

    private func truncate(_ text: String, maxCharacters: Int) -> String {
        guard text.count > maxCharacters else { return text }
        return String(text.prefix(maxCharacters)) + "..."
    }
}

private struct SearchField: View {
    @Binding var text: String
    var placeholder: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            ZStack(alignment: .trailing) {
                TextField(placeholder, text: $text)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled(true)
                    .padding(.trailing, 26)

                if !text.isEmpty {
                    Button {
                        text = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.trailing, 4)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
