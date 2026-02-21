import Foundation
import MapKit

final class PointAnnotation: MKPointAnnotation {
    let pointId: UUID

    init(pointId: UUID) {
        self.pointId = pointId
        super.init()
    }
}

