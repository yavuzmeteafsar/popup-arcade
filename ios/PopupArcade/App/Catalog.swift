import ArcadeKit

struct CatalogEntry: Identifiable {
    let info: GameInfo
    let make: (ScoreSink) -> ArcadeGame

    var id: String { info.id }
}

struct UpcomingEntry: Identifiable {
    let id: String
    let name: String
    let icon: String
}

enum Catalog {
    static let games: [CatalogEntry] = [
        CatalogEntry(info: Hopproo.info) { Hopproo(scores: $0) },
        CatalogEntry(info: Polyfall.info) { Polyfall(scores: $0) },
        CatalogEntry(info: Flagfield.info) { Flagfield(scores: $0) },
        CatalogEntry(info: Noughtline.info) { Noughtline(scores: $0) },
        CatalogEntry(info: Laneweave.info) { Laneweave(scores: $0) },
        CatalogEntry(info: Pingpix.info) { Pingpix(scores: $0) },
    ]

    static let upcoming: [UpcomingEntry] = [
        UpcomingEntry(id: "snake", name: "Snake", icon: "snake"),
    ]

    static func entry(_ id: String) -> CatalogEntry? {
        games.first { $0.id == id }
    }
}
