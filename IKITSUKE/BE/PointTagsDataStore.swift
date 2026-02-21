import Dependencies
import Foundation
import GRDB
import SQLiteData
import StructuredQueries

struct PointTagsDataStore: Sendable {
    var replaceAll: @Sendable (_ pointId: UUID, _ tagIds: Set<UUID>) throws -> Void
}

extension PointTagsDataStore: DependencyKey {
    static let liveValue = PointTagsDataStore(
        replaceAll: { pointId, tagIds in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try PointTag.where { $0.pointId == pointId }.delete().execute(db)
                for tagId in tagIds {
                    let row = PointTag(pointId: pointId, tagId: tagId)
                    try PointTag.insert { row }.execute(db)
                }
            }
        }
    )
}

extension DependencyValues {
    var pointTagsDataStore: PointTagsDataStore {
        get { self[PointTagsDataStore.self] }
        set { self[PointTagsDataStore.self] = newValue }
    }
}
