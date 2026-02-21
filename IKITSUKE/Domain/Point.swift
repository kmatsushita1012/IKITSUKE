import CoreLocation
import Foundation
import SQLiteData

@Table
struct Point: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var name: String
    var description: String
    var latitude: Double
    var longitude: Double
    var address: String?
    var createdAt: Date
    var updatedAt: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    init(
        id: UUID = UUID(),
        name: String,
        description: String = "",
        latitude: Double,
        longitude: Double,
        address: String? = nil,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.latitude = latitude
        self.longitude = longitude
        self.address = address
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

