//
//  IKITSUKEApp.swift
//  IKITSUKE
//
//  Created by 松下和也 on 2026/02/19.
//

import SwiftUI
import Dependencies
import SQLiteData

@main
struct IKITSUKEApp: App {
    init() {
        prepareDependencies {
            do {
                $0.defaultDatabase = try AppDatabase.makeQueue()
            } catch {
                fatalError("Failed to set up database: \(error)")
            }
        }
        

        UserDefaults.standard.register(defaults: [
            AppDefaults.UserDefaultsKey.notificationRadiusMeters: AppDefaults.defaultNotificationRadiusMeters,
            AppDefaults.UserDefaultsKey.reenterIntervalSeconds: AppDefaults.reenterIntervalSeconds,
            AppDefaults.UserDefaultsKey.reenterMinDistanceMeters: AppDefaults.reenterMinDistanceMeters,
            AppDefaults.UserDefaultsKey.snoozeIntervalSeconds: AppDefaults.snoozeIntervalSeconds,
        ])
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
