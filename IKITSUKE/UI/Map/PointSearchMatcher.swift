import Foundation

enum PointSearchMatcher {
    static func filter(
        points: [Point],
        entries: [Entry],
        pointTags: [PointTag],
        query: String,
        selectedTagId: UUID?
    ) -> [Point] {
        let normalizedTokens = tokenize(query)
        let entriesByPointId = Dictionary(grouping: entries, by: \.pointId)
        let tagIdsByPointId = Dictionary(grouping: pointTags, by: \.pointId)
            .mapValues { Set($0.map(\.tagId)) }

        return points.filter { point in
            if let selectedTagId {
                let pointTagIds = tagIdsByPointId[point.id] ?? []
                guard pointTagIds.contains(selectedTagId) else { return false }
            }

            guard !normalizedTokens.isEmpty else { return true }

            let entryTitles = entriesByPointId[point.id]?.map(\.title) ?? []
            let candidates = [point.name] + entryTitles
            let normalizedCandidates = candidates.map(normalize)

            return normalizedTokens.allSatisfy { token in
                normalizedCandidates.contains { $0.contains(token) }
            }
        }
    }

    private static func tokenize(_ text: String) -> [String] {
        normalize(text)
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
    }

    private static func normalize(_ text: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        let folded = trimmed.folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: Locale(identifier: "ja_JP")
        )
        let kanaFolded = folded.applyingTransform(.hiraganaToKatakana, reverse: false) ?? folded
        return kanaFolded.replacingOccurrences(
            of: "\\s+",
            with: " ",
            options: .regularExpression
        )
    }
}
