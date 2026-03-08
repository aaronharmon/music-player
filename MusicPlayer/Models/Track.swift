import Foundation

struct Track: Identifiable, Codable, Equatable, Hashable {
    let id: UUID
    let url: URL
    var title: String
    var artist: String
    var albumArtist: String
    var album: String
    var trackNumber: Int?
    var discNumber: Int?
    var duration: TimeInterval
    var artworkData: Data?
    var genre: String?
    var year: Int?

    static func == (lhs: Track, rhs: Track) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
