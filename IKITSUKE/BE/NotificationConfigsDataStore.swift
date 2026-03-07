import Dependencies
import Foundation
import GRDB
import SQLiteData
import StructuredQueries

enum EnableLimitResolution: Sendable, Equatable {
    case enabled
    case alreadyEnabled
    case needsManual
    case autoReplaced(disabledPointId: UUID)
}

enum EnableStrategy: Sendable, Equatable {
    case manual
    case autoOldest
}

struct NotificationConfigsDataStore: Sendable {
    var fetch: @Sendable (UUID) throws -> NotificationConfig?
    var fetchByPoint: @Sendable (UUID) throws -> [NotificationConfig]
    var fetchEnabled: @Sendable () throws -> [NotificationConfig]
    var upsert: @Sendable (NotificationConfig) throws -> Void
    var setEnabled: @Sendable (UUID, Bool, EnableStrategy) throws -> EnableLimitResolution
    var disable: @Sendable (UUID) throws -> Void
    var setLastFiredAt: @Sendable (UUID, Date?) throws -> Void
}

extension NotificationConfigsDataStore: DependencyKey {
    static let liveValue: NotificationConfigsDataStore = NotificationConfigsDataStore(
        fetch: { notificationId in
            @Dependency(\.defaultDatabase) var database
            return try database.read { db in
                try NotificationConfig.find(notificationId).fetchOne(db)
            }
        },
        fetchByPoint: { pointId in
            @Dependency(\.defaultDatabase) var database
            return try database.read { db in
                try NotificationConfig
                    .all
                    .fetchAll(db)
                    .filter { $0.pointId == pointId }
            }
        },
        fetchEnabled: {
            @Dependency(\.defaultDatabase) var database
            return try database.read { db in
                try NotificationConfig
                    .where(\.isEnabled)
                    .fetchAll(db)
            }
        },
        upsert: { config in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                try NotificationConfig.upsert { config }.execute(db)
            }
        },
        setEnabled: { notificationId, isEnabled, strategy in
            @Dependency(\.defaultDatabase) var database
            return try database.write { db in
                let existing = try NotificationConfig.find(notificationId).fetchOne(db)

                if isEnabled == false {
                    guard var config = existing else { return .enabled }
                    config.isEnabled = false
                    try NotificationConfig.upsert { config }.execute(db)
                    return .enabled
                }

                guard var config = existing else { return .needsManual }
                if config.isEnabled == true {
                    return .alreadyEnabled
                }

                let enabledConfigs = try NotificationConfig
                    .where(\.isEnabled)
                    .fetchAll(db)

                if enabledConfigs.count < AppDefaults.maxActiveNotifications {
                    config.isEnabled = true
                    config.lastEnabledAt = .now
                    try NotificationConfig.upsert { config }.execute(db)
                    return .enabled
                }

                switch strategy {
                case .manual:
                    return .needsManual

                case .autoOldest:
                    guard let toDisable = enabledConfigs
                        .min(by: { ($0.lastEnabledAt ?? .distantPast) < ($1.lastEnabledAt ?? .distantPast) })
                    else { return .needsManual }

                    var disabled = toDisable
                    disabled.isEnabled = false
                    try NotificationConfig.upsert { disabled }.execute(db)

                    config.isEnabled = true
                    config.lastEnabledAt = .now
                    try NotificationConfig.upsert { config }.execute(db)

                    return .autoReplaced(disabledPointId: toDisable.id)
                }
            }
        },
        disable: { notificationId in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                guard var config = try NotificationConfig.find(notificationId).fetchOne(db) else { return }
                config.isEnabled = false
                try NotificationConfig.upsert { config }.execute(db)
            }
        },
        setLastFiredAt: { notificationId, lastFiredAt in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                guard var config = try NotificationConfig.find(notificationId).fetchOne(db) else { return }
                config.lastFiredAt = lastFiredAt
                try NotificationConfig.upsert { config }.execute(db)
            }
        }
    )
}

extension DependencyValues {
    var notificationConfigsDataStore: NotificationConfigsDataStore {
        get { self[NotificationConfigsDataStore.self] }
        set { self[NotificationConfigsDataStore.self] = newValue }
    }
}
