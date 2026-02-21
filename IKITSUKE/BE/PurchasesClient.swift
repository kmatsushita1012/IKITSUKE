import Dependencies
import Foundation

struct PurchasesClient: Sendable {
    var canCreateCustomTags: @Sendable () async -> Bool
}

extension PurchasesClient: DependencyKey {
    /// Temporary mock: allow everything without purchases.
    static let liveValue = PurchasesClient(
        canCreateCustomTags: { true }
    )

    static let testValue = PurchasesClient(
        canCreateCustomTags: { true }
    )
}

extension DependencyValues {
    var purchases: PurchasesClient {
        get { self[PurchasesClient.self] }
        set { self[PurchasesClient.self] = newValue }
    }
}

