import SQLiteData
import SwiftUI

struct MapScreen: View {
    @FetchAll(Point.order(by: \.updatedAt)) private var points
    @FetchAll(Entry.order(by: \.sortOrder)) private var entries
    @FetchAll(PointTag.all) private var pointTags
    @FetchAll(Tag.order(by: \.name)) private var tags

    @Binding var path: [AppRoute]

    @State private var editorMode: PointEditorScreen.Mode?
    @State private var searchQuery = ""
    @State private var selectedTagId: UUID?

    private var filteredPoints: [Point] {
        PointSearchMatcher.filter(
            points: points,
            entries: entries,
            pointTags: pointTags,
            query: searchQuery,
            selectedTagId: selectedTagId
        )
    }

    private var selectedTagName: String {
        guard let selectedTagId,
              let tag = tags.first(where: { $0.id == selectedTagId })
        else { return "タグ" }
        return tag.name
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            MKMapViewRepresentable(
                points: filteredPoints,
                onLongPress: { coordinate in
                    editorMode = .create(coordinate: coordinate, suggestedName: nil)
                },
                onSelectPoint: { pointId in
                    guard let point = points.first(where: { $0.id == pointId }) else { return }
                    editorMode = .edit(point)
                },
                onSelectPOI: { selection in
                    editorMode = .create(coordinate: selection.coordinate, suggestedName: selection.name)
                }
            )
            .ignoresSafeArea()
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigation) {
                Button {
                    path.append(.notifications)
                } label: {
                    Image(systemName: "bell")
                }

                Button {
                    path.append(.settings)
                } label: {
                    Image(systemName: "gearshape")
                }
            }
        }
        .sheet(item: $editorMode) { editorMode in
            PointEditorScreen(
                mode: editorMode,
                onRequestOpenNotifications: { path.append(.notifications) }
            )
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Menu {
                        Button("すべて") {
                            selectedTagId = nil
                        }
                        ForEach(tags) { tag in
                            Button(tag.name) {
                                selectedTagId = tag.id
                            }
                        }
                    } label: {
                        Label(selectedTagName, systemImage: "tag")
                            .lineLimit(1)
                    }
                    .buttonStyle(.bordered)

                    TextField("🔍 地点名・買うもの/やること", text: $searchQuery)
                        .textFieldStyle(.roundedBorder)

                    if !searchQuery.isEmpty || selectedTagId != nil {
                        Button {
                            searchQuery = ""
                            selectedTagId = nil
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("\(filteredPoints.count)件")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(.ultraThinMaterial)
        }
        .onReceive(NotificationCenter.default.publisher(for: .ikitsukeDidOpenPointFromNotification)) { notification in
            guard let pointId = notification.object as? UUID,
                  let point = points.first(where: { $0.id == pointId })
            else { return }
            editorMode = .edit(point)
        }
    }
}
