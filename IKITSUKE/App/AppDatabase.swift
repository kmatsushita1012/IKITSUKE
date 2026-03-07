import Foundation
import GRDB
import SQLiteData
import StructuredQueries

enum AppDatabase {
    static func makeQueue() throws -> DatabaseQueue {
        let databasePath = URL.documentsDirectory
            .appending(path: "ikitsuke.sqlite")
            .path()

        let database: DatabaseQueue = try DatabaseQueue(path: databasePath)
        try migrator.migrate(database)
        try seedDefaultsIfNeeded(database)
        return database
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()

        migrator.eraseDatabaseOnSchemaChange = true

        migrator.registerMigration("schema_v1_current_entities") { db in
            try db.execute(sql: "PRAGMA foreign_keys = ON;")

            try db.execute(
                sql: """
                CREATE TABLE points (
                  id BLOB PRIMARY KEY NOT NULL,
                  name TEXT NOT NULL,
                  description TEXT NOT NULL,
                  latitude REAL NOT NULL,
                  longitude REAL NOT NULL,
                  address TEXT,
                  createdAt DATETIME NOT NULL,
                  updatedAt DATETIME NOT NULL
                );
                """
            )
            try db.execute(sql: "CREATE INDEX points_updatedAt ON points(updatedAt);")

            try db.execute(
                sql: """
                CREATE TABLE entries (
                  id BLOB PRIMARY KEY NOT NULL,
                  pointId BLOB NOT NULL REFERENCES points(id) ON DELETE CASCADE,
                  title TEXT NOT NULL,
                  sortOrder INTEGER NOT NULL DEFAULT 0
                );
                """
            )
            try db.execute(sql: "CREATE INDEX entries_pointId ON entries(pointId);")

            try db.execute(
                sql: """
                CREATE TABLE tags (
                  id BLOB PRIMARY KEY NOT NULL,
                  name TEXT NOT NULL,
                  colorHex TEXT NOT NULL
                );
                """
            )
            try db.execute(sql: "CREATE UNIQUE INDEX tags_name ON tags(name);")

            try db.execute(
                sql: """
                CREATE TABLE pointTags (
                  id BLOB PRIMARY KEY NOT NULL,
                  pointId BLOB NOT NULL REFERENCES points(id) ON DELETE CASCADE,
                  tagId BLOB NOT NULL REFERENCES tags(id) ON DELETE CASCADE
                );
                """
            )
            try db.execute(sql: "CREATE UNIQUE INDEX pointTags_unique ON pointTags(pointId, tagId);")
            try db.execute(sql: "CREATE INDEX pointTags_tagId ON pointTags(tagId);")

            try db.execute(
                sql: """
                CREATE TABLE notificationConfigs (
                  id BLOB PRIMARY KEY NOT NULL,
                  pointId BLOB NOT NULL REFERENCES points(id) ON DELETE CASCADE,
                  isEnabled INTEGER NOT NULL DEFAULT 0,
                  description TEXT NOT NULL DEFAULT '',
                  alertType TEXT NOT NULL DEFAULT 'repeat',
                  lastEnabledAt DATETIME,
                  lastFiredAt DATETIME
                );
                """
            )
            try db.execute(sql: "CREATE INDEX notificationConfigs_isEnabled ON notificationConfigs(isEnabled);")
            try db.execute(sql: "CREATE INDEX notificationConfigs_pointId ON notificationConfigs(pointId);")
        }

        return migrator
    }

    private static func seedDefaultsIfNeeded(_ dbQueue: DatabaseQueue) throws {
        try dbQueue.write { db in
            let existing = try Tag.all.fetchAll(db)
            guard existing.isEmpty else { return }

            for tag in Tag.defaults {
                try Tag.insert { tag }.execute(db)
            }
        }
    }
}
