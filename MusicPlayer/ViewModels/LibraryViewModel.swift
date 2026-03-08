import Foundation
import Observation

enum TrackSortKey: String, CaseIterable {
    case title
    case artist
    case album
}

@Observable
final class LibraryViewModel {

    var tracks: [Track] = []
    var isScanning: Bool = false
    var scanError: Error? = nil
    private(set) var currentFolder: URL? = nil

    private let scanner = LibraryScanner()

    // MARK: - Scanning

    @MainActor
    func scan(folder: URL) async {
        currentFolder = folder
        isScanning = true
        tracks = []
        scanError = nil
        defer { isScanning = false }
        for await batch in scanner.stream(folder: folder) {
            tracks.append(contentsOf: batch)
        }
        let snapshot = tracks
        Task.detached(priority: .background) {
            LibraryCache.save(tracks: snapshot, folder: folder)
        }
    }

    @MainActor
    func refresh() async {
        guard let folder = currentFolder else { return }
        await scan(folder: folder)
    }

    @MainActor
    func loadCached(folder: URL) -> Bool {
        guard let cached = LibraryCache.load(folder: folder) else { return false }
        currentFolder = folder
        tracks = cached
        return true
    }

    // MARK: - Sorting

    func sortedTracks(by key: TrackSortKey) -> [Track] {
        switch key {
        case .title:
            return tracks.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
        case .artist:
            return tracks.sorted {
                let cmp = $0.artist.localizedCaseInsensitiveCompare($1.artist)
                if cmp != .orderedSame { return cmp == .orderedAscending }
                return $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
            }
        case .album:
            return tracks.sorted {
                let cmp = $0.album.localizedCaseInsensitiveCompare($1.album)
                if cmp != .orderedSame { return cmp == .orderedAscending }
                let d0 = $0.discNumber ?? 1, d1 = $1.discNumber ?? 1
                if d0 != d1 { return d0 < d1 }
                let t0 = $0.trackNumber ?? Int.max, t1 = $1.trackNumber ?? Int.max
                return t0 < t1
            }
        }
    }

    // MARK: - Albums

    var albums: [Album] {
        var groups: [String: (albumArtist: String, tracks: [Track])] = [:]
        for track in tracks {
            let key = "\(track.album.lowercased())//\(track.albumArtist.lowercased())"
            if groups[key] == nil {
                groups[key] = (albumArtist: track.albumArtist, tracks: [])
            }
            groups[key]!.tracks.append(track)
        }

        return groups.map { (key, value) in
            let parts = key.components(separatedBy: "//")
            let albumTitle = value.tracks.first?.album ?? parts.first ?? ""
            let artist = value.albumArtist
            let artwork = value.tracks.compactMap { $0.artworkData }.first
            let sorted = value.tracks.sorted {
                let d0 = $0.discNumber ?? 1, d1 = $1.discNumber ?? 1
                if d0 != d1 { return d0 < d1 }
                let t0 = $0.trackNumber ?? Int.max, t1 = $1.trackNumber ?? Int.max
                return t0 < t1
            }
            return Album(
                id: Album.stableID(title: albumTitle, artist: artist),
                title: albumTitle,
                artist: artist,
                artworkData: artwork,
                tracks: sorted
            )
        }.sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }
    }
}
