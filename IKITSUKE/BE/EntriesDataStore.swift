import Dependencies
import Foundation
import GRDB
import SQLiteData
import StructuredQueries

struct EntriesDataStore: Sendable {
    var replaceAll: @Sendable (_ pointId: UUID, _ titlesInOrder: [String]) throws -> Void
}

extension EntriesDataStore: DependencyKey {
    static let liveValue = EntriesDataStore(
        replaceAll: { pointId, titlesInOrder in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try Entry.where { $0.pointId == pointId }.delete().execute(db)
                for (index, title) in titlesInOrder.enumerated() {
                    let entry = Entry(pointId: pointId, title: title, sortOrder: index)
                    try Entry.insert { entry }.execute(db)
                }
            }
        }
    )
}

extension DependencyValues {
    var entriesDataStore: EntriesDataStore {
        get { self[EntriesDataStore.self] }
        set { self[EntriesDataStore.self] = newValue }
    }
}
