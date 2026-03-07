import CoreLocation
import SQLiteData
import SwiftUI

struct MapScreen: View {
    @FetchAll(Point.order(by: \.updatedAt)) private var points
    @FetchAll(Entry.order(by: \.sortOrder)) private var entries
    @FetchAll(PointTag.all) private var pointTags
    @FetchAll(Tag.order(by: \.name)) private var tags

    @Binding var path: [AppRoute]

    @State private var searchQuery = ""
    @State private var selectedTagId: UUID?
    @State private var isSearchSheetPresented = true
    @State private var searchSheetDetent: PresentationDetent = .height(120)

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
                    isSearchSheetPresented = false
                    path.append(.createPoint(latitude: coordinate.latitude, longitude: coordinate.longitude, suggestedName: nil))
                },
                onSelectPoint: { pointId in
                    isSearchSheetPresented = false
                    path.append(.editPoint(pointId: pointId))
                },
                onSelectPOI: { selection in
                    isSearchSheetPresented = false
                    path.append(.createPoint(latitude: selection.coordinate.latitude, longitude: selection.coordinate.longitude, suggestedName: selection.name))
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
            ToolbarItem(placement: .primaryAction) {
                Button {
                    path.append(.createNotification(pointId: nil))
                } label: {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $isSearchSheetPresented) {
            PointSearchSheet(
                points: filteredPoints,
                entries: entries,
                tags: tags,
                selectedTagId: $selectedTagId,
                query: $searchQuery,
                detent: $searchSheetDetent
            )
            .interactiveDismissDisabled(true)
            .presentationDetents([.height(120), .medium, .large], selection: $searchSheetDetent)
            .presentationDragIndicator(.visible)
            .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
        .onReceive(NotificationCenter.default.publisher(for: .ikitsukeDidOpenPointFromNotification)) { notification in
            guard let pointId = notification.object as? UUID else { return }
            isSearchSheetPresented = false
            path.append(.editPoint(pointId: pointId))
        }
        .onAppear {
            isSearchSheetPresented = true
        }
    }
}
