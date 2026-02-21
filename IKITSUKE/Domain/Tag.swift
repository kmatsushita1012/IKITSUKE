import Foundation
import SQLiteData

@Table
struct Tag: Identifiable, Codable, Equatable, Sendable {
    let id: UUID
    var name: String
    var colorHex: String

    init(id: UUID = UUID(), name: String, colorHex: String) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
    }
}

extension Tag {
    static var defaults: [Tag] {
        [
            Tag(name: "Food", colorHex: "#FF6B6B"),
            Tag(name: "Cafe", colorHex: "#C77DFF"),
            Tag(name: "Drugstore", colorHex: "#4D96FF"),
            Tag(name: "Supermarket", colorHex: "#2EC4B6"),
        ]
    }
}

