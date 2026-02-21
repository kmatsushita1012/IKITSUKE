import Foundation
import SQLiteData

@Table
struct Entry: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var pointId: UUID
    var title: String
    var sortOrder: Int

    init(
        id: UUID = UUID(),
        pointId: UUID,
        title: String,
        sortOrder: Int = 0
    ) {
        self.id = id
        self.pointId = pointId
        self.title = title
        self.sortOrder = sortOrder
    }
}

