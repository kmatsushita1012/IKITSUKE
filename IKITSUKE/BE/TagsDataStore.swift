import Dependencies
import Foundation
import GRDB
import SQLiteData
import StructuredQueries

struct TagsDataStore: Sendable {
    var upsert: @Sendable (Tag) throws -> Void
    var delete: @Sendable (UUID) throws -> Void
}

extension TagsDataStore: DependencyKey {
    static let liveValue = TagsDataStore(
        upsert: { tag in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try Tag.upsert { tag }.execute(db)
            }
        },
        delete: { id in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try Tag.find(id).delete().execute(db)
            }
        }
    )
}

extension DependencyValues {
    var tagsDataStore: TagsDataStore {
        get { self[TagsDataStore.self] }
        set { self[TagsDataStore.self] = newValue }
    }
}
