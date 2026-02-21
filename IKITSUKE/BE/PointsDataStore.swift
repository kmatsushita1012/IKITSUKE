import Dependencies
import Foundation
import GRDB
import SQLiteData
import StructuredQueries

struct PointsDataStore: Sendable {
    var upsert: @Sendable (Point) throws -> Void
    var delete: @Sendable (UUID) throws -> Void
}

extension PointsDataStore: DependencyKey {
    static let liveValue = PointsDataStore(
        upsert: { point in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try Point.upsert { point }.execute(db)
            }
        },
        delete: { id in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try Point.find(id).delete().execute(db)
            }
        }
    )
}

extension DependencyValues {
    var pointsDataStore: PointsDataStore {
        get { self[PointsDataStore.self] }
        set { self[PointsDataStore.self] = newValue }
    }
}
