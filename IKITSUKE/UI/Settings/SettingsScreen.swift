import SwiftUI

struct SettingsScreen: View {
    @AppStorage(AppDefaults.UserDefaultsKey.notificationRadiusMeters)
    private var notificationRadiusMeters: Double = AppDefaults.defaultNotificationRadiusMeters

    @AppStorage(AppDefaults.UserDefaultsKey.reenterIntervalSeconds)
    private var reenterIntervalSeconds: Double = AppDefaults.reenterIntervalSeconds

    @AppStorage(AppDefaults.UserDefaultsKey.reenterMinDistanceMeters)
    private var reenterMinDistanceMeters: Double = AppDefaults.reenterMinDistanceMeters

    @AppStorage(AppDefaults.UserDefaultsKey.snoozeIntervalSeconds)
    private var snoozeIntervalSeconds: Double = AppDefaults.snoozeIntervalSeconds

    private var notificationRadiusMetersInt: Binding<Int> {
        Binding(
            get: { Int(notificationRadiusMeters) },
            set: { notificationRadiusMeters = Double($0) }
        )
    }

    private var reenterIntervalMinutes: Binding<Int> {
        Binding(
            get: { max(1, Int(reenterIntervalSeconds / 60)) },
            set: { reenterIntervalSeconds = Double(max(1, $0) * 60) }
        )
    }

    private var reenterMinDistanceMetersInt: Binding<Int> {
        Binding(
            get: { Int(reenterMinDistanceMeters) },
            set: { reenterMinDistanceMeters = Double($0) }
        )
    }

    private var snoozeIntervalMinutes: Binding<Int> {
        Binding(
            get: { max(1, Int(snoozeIntervalSeconds / 60)) },
            set: { snoozeIntervalSeconds = Double(max(1, $0) * 60) }
        )
    }

    var body: some View {
        Form {
            Section("通知") {
                LabeledContent("通知半径 (m)") {
                    TextField("", value: notificationRadiusMetersInt, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }
                LabeledContent("再送信間隔 (分)") {
                    TextField("", value: reenterIntervalMinutes, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }
                LabeledContent("再送信距離 (m)") {
                    TextField("", value: reenterMinDistanceMetersInt, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }
                LabeledContent("スヌーズ間隔 (分)") {
                    TextField("", value: snoozeIntervalMinutes, format: .number)
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 90)
                }
            }

            Section("タグ") {
                NavigationLink("タグを編集") {
                    TagListScreen()
                }
            }
        }
        .navigationTitle("設定")
    }
}
