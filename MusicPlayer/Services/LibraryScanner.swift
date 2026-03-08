import Foundation
import AVFoundation

actor LibraryScanner {

    static let supportedExtensions: Set<String> = [
        "mp3", "m4a", "aiff", "aif", "wav", "flac", "caf", "alac", "mp4", "ogg"
    ]

    private static let concurrencyLimit = 8

    /// Scan a folder and return all tracks. Used by tests.
    func scan(folder: URL) async throws -> [Track] {
        let fileURLs = collectAudioFiles(in: folder)
        guard !fileURLs.isEmpty else { return [] }
        return await withTaskGroup(of: Track?.self) { group in
            var tracks: [Track] = []
            tracks.reserveCapacity(fileURLs.count)
            var iterator = fileURLs.makeIterator()
            // Seed up to the concurrency limit
            for _ in 0..<min(Self.concurrencyLimit, fileURLs.count) {
                if let url = iterator.next() { group.addTask { await Self.makeTrack(from: url) } }
            }
            // Sliding window: as each task completes, start the next
            for await result in group {
                if let track = result { tracks.append(track) }
                if let url = iterator.next() { group.addTask { await Self.makeTrack(from: url) } }
            }
            return tracks
        }
    }

    /// Streaming scan — yields batches of tracks as they're ready. Used by the UI for progressive loading.
    nonisolated func stream(folder: URL, batchSize: Int = 20) -> AsyncStream<[Track]> {
        let fileURLs = collectAudioFiles(in: folder)
        return AsyncStream { continuation in
            Task {
                guard !fileURLs.isEmpty else { continuation.finish(); return }
                await withTaskGroup(of: Track?.self) { group in
                    var batch: [Track] = []
                    var iterator = fileURLs.makeIterator()
                    for _ in 0..<min(Self.concurrencyLimit, fileURLs.count) {
                        if let url = iterator.next() { group.addTask { await Self.makeTrack(from: url) } }
                    }
                    for await result in group {
                        if let url = iterator.next() { group.addTask { await Self.makeTrack(from: url) } }
                        if let track = result {
                            batch.append(track)
                            if batch.count >= batchSize {
                                continuation.yield(batch)
                                batch = []
                            }
                        }
                    }
                    if !batch.isEmpty { continuation.yield(batch) }
                    continuation.finish()
                }
            }
        }
    }

    // MARK: - Private

    nonisolated private func collectAudioFiles(in folder: URL) -> [URL] {
        var results: [URL] = []
        guard let enumerator = FileManager.default.enumerator(
            at: folder,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        ) else { return results }

        for case let url as URL in enumerator {
            let ext = url.pathExtension.lowercased()
            if Self.supportedExtensions.contains(ext) {
                results.append(url)
            }
        }
        return results
    }

    nonisolated private static func makeTrack(from url: URL) async -> Track? {
        let asset = AVURLAsset(url: url)
        guard let metadata = try? await asset.load(.metadata),
              let duration = try? await asset.load(.duration).seconds else { return nil }

        var title = url.deletingPathExtension().lastPathComponent
        var artist = ""
        var albumArtist = ""
        var album = ""
        var trackNumber: Int? = nil
        var discNumber: Int? = nil
        var artworkData: Data? = nil
        var genre: String? = nil
        var year: Int? = nil

        for item in metadata {
            guard let key = item.commonKey else { continue }
            switch key {
            case .commonKeyTitle:
                if let v = try? await item.load(.stringValue), !v.isEmpty { title = v }
            case .commonKeyArtist:
                if let v = try? await item.load(.stringValue), !v.isEmpty { artist = v }
            case .commonKeyAlbumName:
                if let v = try? await item.load(.stringValue), !v.isEmpty { album = v }
            case .commonKeyArtwork:
                artworkData = try? await item.load(.dataValue)
            default:
                break
            }
        }

        // ID3 track number
        let trackItems = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataTrackNumber)
        if let first = trackItems.first, let str = try? await first.load(.stringValue) {
            trackNumber = Int(str.components(separatedBy: "/").first ?? str)
        }

        // ID3 disc number
        let discItems = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataPartOfASet)
        if let first = discItems.first, let str = try? await first.load(.stringValue) {
            discNumber = Int(str.components(separatedBy: "/").first ?? str)
        }

        // ID3 album artist (TPE2)
        let albumArtistItems = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataBand)
        if let first = albumArtistItems.first, let str = try? await first.load(.stringValue), !str.isEmpty {
            albumArtist = str
        }

        // iTunes album artist
        if albumArtist.isEmpty {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .iTunesMetadataAlbumArtist)
            if let first = items.first, let str = try? await first.load(.stringValue), !str.isEmpty {
                albumArtist = str
            }
        }

        // iTunes track number
        if trackNumber == nil {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .iTunesMetadataTrackNumber)
            if let first = items.first, let num = try? await first.load(.numberValue) {
                trackNumber = num.intValue
            }
        }

        // iTunes disc number
        if discNumber == nil {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .iTunesMetadataDiscNumber)
            if let first = items.first, let num = try? await first.load(.numberValue) {
                discNumber = num.intValue
            }
        }

        // Genre (ID3 TCON)
        let genreItems = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataContentType)
        if let first = genreItems.first, let str = try? await first.load(.stringValue), !str.isEmpty {
            genre = str
        }
        if genre == nil {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .iTunesMetadataUserGenre)
            if let first = items.first, let str = try? await first.load(.stringValue), !str.isEmpty {
                genre = str
            }
        }

        // Year (ID3 TDRC / TYER)
        let yearItems = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataRecordingTime)
        if let first = yearItems.first, let str = try? await first.load(.stringValue) {
            year = Int(str.prefix(4))
        }
        if year == nil {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .id3MetadataYear)
            if let first = items.first, let str = try? await first.load(.stringValue) {
                year = Int(str.prefix(4))
            }
        }
        if year == nil {
            let items = AVMetadataItem.metadataItems(from: metadata, filteredByIdentifier: .iTunesMetadataReleaseDate)
            if let first = items.first, let str = try? await first.load(.stringValue) {
                year = Int(str.prefix(4))
            }
        }

        if albumArtist.isEmpty { albumArtist = artist }

        return Track(
            id: UUID(),
            url: url,
            title: title,
            artist: artist,
            albumArtist: albumArtist,
            album: album,
            trackNumber: trackNumber,
            discNumber: discNumber,
            duration: max(duration, 0),
            artworkData: artworkData,
            genre: genre,
            year: year
        )
    }
}
