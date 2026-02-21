import SQLiteData
import SwiftUI

struct MapScreen: View {
    @FetchAll(Point.order(by: \.updatedAt)) private var points

    @Binding var path: [AppRoute]

    @State private var editorMode: PointEditorScreen.Mode?

    var body: some View {
        ZStack(alignment: .topLeading) {
            MKMapViewRepresentable(
                points: points,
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
        .onReceive(NotificationCenter.default.publisher(for: .ikitsukeDidOpenPointFromNotification)) { notification in
            guard let pointId = notification.object as? UUID,
                  let point = points.first(where: { $0.id == pointId })
            else { return }
            editorMode = .edit(point)
        }
    }
}
