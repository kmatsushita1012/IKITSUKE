import MapKit
import SwiftUI

struct MKMapViewRepresentable: UIViewRepresentable {
    struct POISelection: Sendable {
        var name: String?
        var coordinate: CLLocationCoordinate2D
    }

    var points: [Point]
    var onLongPress: @Sendable (CLLocationCoordinate2D) -> Void
    var onSelectPoint: @Sendable (UUID) -> Void
    var onSelectPOI: @Sendable (POISelection) -> Void

    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView(frame: .zero)
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.showsUserTrackingButton = true
        mapView.pointOfInterestFilter = .includingAll
        mapView.showsCompass = false
        mapView.selectableMapFeatures = .pointsOfInterest

        let longPress = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )
        longPress.minimumPressDuration = 0.5
        mapView.addGestureRecognizer(longPress)

        mapView.setVisibleMapRect(.world, animated: false)
        return mapView
    }

    func updateUIView(_ mapView: MKMapView, context: Context) {
        context.coordinator.parent = self
        syncPointAnnotations(on: mapView)
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    private func syncPointAnnotations(on mapView: MKMapView) {
        let existing = mapView.annotations.compactMap { $0 as? PointAnnotation }
        let existingById = Dictionary(uniqueKeysWithValues: existing.map { ($0.pointId, $0) })
        let wantedIds = Set(points.map(\.id))

        for annotation in existing where !wantedIds.contains(annotation.pointId) {
            mapView.removeAnnotation(annotation)
        }

        for point in points {
            if let annotation = existingById[point.id] {
                annotation.title = point.name
                annotation.coordinate = point.coordinate
            } else {
                let annotation = PointAnnotation(pointId: point.id)
                annotation.title = point.name
                annotation.coordinate = point.coordinate
                mapView.addAnnotation(annotation)
            }
        }
    }

    final class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MKMapViewRepresentable

        init(parent: MKMapViewRepresentable) {
            self.parent = parent
        }

        @objc func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
            guard gesture.state == .began, let mapView = gesture.view as? MKMapView else { return }
            let point = gesture.location(in: mapView)
            let coordinate = mapView.convert(point, toCoordinateFrom: mapView)
            parent.onLongPress(coordinate)
        }

        func mapView(_ mapView: MKMapView, didSelect annotation: any MKAnnotation) {
            defer { mapView.deselectAnnotation(annotation, animated: true) }

            if let annotation = annotation as? PointAnnotation {
                parent.onSelectPoint(annotation.pointId)
                return
            }

            if annotation is MKUserLocation {
                return
            }

            if let feature = annotation as? MKMapFeatureAnnotation {
                print(feature)
                parent.onSelectPOI(POISelection(name: feature.title, coordinate: feature.coordinate))
                return
            }
        }
    }
}
