import Foundation

enum LibraryCache {

    private struct CacheFile: Codable {
        let folderPath: String
        let tracks: [Track]          // artworkData always nil — stored separately
        let artworks: [String: Data]  // key: "album//albumArtist"
    }

    private static var cacheURL: URL? {
        guard let support = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else { return nil }
        let dir = support.appendingPathComponent("MusicPlayer", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("library-cache.json")
    }

    static func save(tracks: [Track], folder: URL) {
        guard let url = cacheURL else { return }

        // Collect one artwork per album
        var artworks: [String: Data] = [:]
        for track in tracks {
            if let data = track.artworkData {
                let key = artworkKey(for: track)
                if artworks[key] == nil { artworks[key] = data }
            }
        }

        // Strip per-track artwork to avoid storing it N times
        let stripped = tracks.map { t -> Track in
            var copy = t; copy.artworkData = nil; return copy
        }

        let file = CacheFile(folderPath: folder.path, tracks: stripped, artworks: artworks)
        guard let data = try? JSONEncoder().encode(file) else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// Returns cached tracks for `folder`, or nil if the cache is missing / stale.
    static func load(folder: URL) -> [Track]? {
        guard let url = cacheURL,
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(CacheFile.self, from: data),
              file.folderPath == folder.path
        else { return nil }

        // Reattach artwork
        return file.tracks.map { track in
            var t = track
            t.artworkData = file.artworks[artworkKey(for: t)]
            return t
        }
    }

    static func clear() {
        guard let url = cacheURL else { return }
        try? FileManager.default.removeItem(at: url)
    }

    private static func artworkKey(for track: Track) -> String {
        "\(track.album.lowercased())//\(track.albumArtist.lowercased())"
    }
}
