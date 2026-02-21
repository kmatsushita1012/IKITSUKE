import Foundation
import SQLiteData

@Table
struct PointTag: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var pointId: UUID
    var tagId: UUID

    init(id: UUID = UUID(), pointId: UUID, tagId: UUID) {
        self.id = id
        self.pointId = pointId
        self.tagId = tagId
    }
}

