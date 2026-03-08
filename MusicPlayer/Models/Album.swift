import Foundation

struct Album: Identifiable {
    let id: UUID
    var title: String
    var artist: String
    var artworkData: Data?
    var tracks: [Track]

    /// Derive a stable ID from the album title + artist so grouping is consistent.
    static func stableID(title: String, artist: String) -> UUID {
        let key = "\(title.lowercased())//\(artist.lowercased())"
        let hash = key.utf8.reduce(UInt64(14695981039346656037)) { acc, byte in
            (acc ^ UInt64(byte)) &* 1099511628211
        }
        // Build a v5-like UUID from the hash
        var bytes = withUnsafeBytes(of: hash.bigEndian) { Array($0) }
        bytes += bytes // 16 bytes total
        bytes[6] = (bytes[6] & 0x0F) | 0x50   // version 5
        bytes[8] = (bytes[8] & 0x3F) | 0x80   // variant
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }

    /// Sorted tracks by disc number then track number.
    var sortedTracks: [Track] {
        tracks.sorted {
            let d0 = $0.discNumber ?? 1
            let d1 = $1.discNumber ?? 1
            if d0 != d1 { return d0 < d1 }
            let t0 = $0.trackNumber ?? Int.max
            let t1 = $1.trackNumber ?? Int.max
            return t0 < t1
        }
    }
}
