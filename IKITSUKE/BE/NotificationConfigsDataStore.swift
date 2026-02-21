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
    var fetchEnabled: @Sendable () throws -> [NotificationConfig]
    var upsert: @Sendable (NotificationConfig) throws -> Void
    var setEnabled: @Sendable (UUID, Bool, EnableStrategy) throws -> EnableLimitResolution
    var disable: @Sendable (UUID) throws -> Void
    var setDescription: @Sendable (UUID, String) throws -> Void
    var setAlertType: @Sendable (UUID, NotificationAlertType) throws -> Void
    var setLastFiredAt: @Sendable (UUID, Date?) throws -> Void
}

extension NotificationConfigsDataStore: DependencyKey {
    static let liveValue: NotificationConfigsDataStore = NotificationConfigsDataStore(
        fetch: { pointId in
            @Dependency(\.defaultDatabase) var database
            return try database.read { db in
                try NotificationConfig.find(pointId).fetchOne(db)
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
        setEnabled: { pointId, isEnabled, strategy in
            @Dependency(\.defaultDatabase) var database
            return try database.write { db in
                let existing = try NotificationConfig.find(pointId).fetchOne(db)

                if isEnabled == false {
                    var config = existing ?? NotificationConfig(id: pointId)
                    config.isEnabled = false
                    try NotificationConfig.upsert { config }.execute(db)
                    return .enabled
                }

                if existing?.isEnabled == true {
                    return .alreadyEnabled
                }

                let enabledConfigs = try NotificationConfig
                    .where(\.isEnabled)
                    .fetchAll(db)

                if enabledConfigs.count < AppDefaults.maxActiveNotifications {
                    var config = existing ?? NotificationConfig(id: pointId)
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

                    var config = existing ?? NotificationConfig(id: pointId)
                    config.isEnabled = true
                    config.lastEnabledAt = .now
                    try NotificationConfig.upsert { config }.execute(db)

                    return .autoReplaced(disabledPointId: toDisable.id)
                }
            }
        },
        disable: { pointId in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                var config = try NotificationConfig.find(pointId).fetchOne(db) ?? NotificationConfig(id: pointId)
                config.isEnabled = false
                try NotificationConfig.upsert { config }.execute(db)
            }
        },
        setDescription: { pointId, description in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                var config = try NotificationConfig.find(pointId).fetchOne(db) ?? NotificationConfig(id: pointId)
                config.description = description
                try NotificationConfig.upsert { config }.execute(db)
            }
        },
        setAlertType: { pointId, alertType in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                var config = try NotificationConfig.find(pointId).fetchOne(db) ?? NotificationConfig(id: pointId)
                config.alertTypeValue = alertType
                try NotificationConfig.upsert { config }.execute(db)
            }
        },
        setLastFiredAt: { pointId, lastFiredAt in
            @Dependency(\.defaultDatabase) var database
            try database.write { db in
                var config = try NotificationConfig.find(pointId).fetchOne(db) ?? NotificationConfig(id: pointId)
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
