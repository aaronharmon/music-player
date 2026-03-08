import XCTest
@testable import MusicPlayer

final class LibraryViewModelTests: XCTestCase {

    // MARK: - Helpers

    private func makeTrack(
        title: String = "Track",
        artist: String = "Artist",
        album: String = "Album",
        albumArtist: String = "",
        trackNumber: Int? = nil,
        discNumber: Int? = nil,
        artworkData: Data? = nil
    ) -> Track {
        Track(
            id: UUID(),
            url: URL(fileURLWithPath: "/tmp/\(title).mp3"),
            title: title,
            artist: artist,
            albumArtist: albumArtist.isEmpty ? artist : albumArtist,
            album: album,
            trackNumber: trackNumber,
            discNumber: discNumber,
            duration: 180,
            artworkData: artworkData,
            genre: nil,
            year: nil
        )
    }

    private func viewModel(with tracks: [Track]) -> LibraryViewModel {
        let vm = LibraryViewModel()
        vm.tracks = tracks
        return vm
    }

    // MARK: - Sorting Tests

    func testSortByTitleAlphabetical() {
        let tracks = [
            makeTrack(title: "Zebra"),
            makeTrack(title: "Apple"),
            makeTrack(title: "Mango"),
        ]
        let vm = viewModel(with: tracks)
        let sorted = vm.sortedTracks(by: .title)
        XCTAssertEqual(sorted.map { $0.title }, ["Apple", "Mango", "Zebra"])
    }

    func testSortByArtistThenTitle() {
        let tracks = [
            makeTrack(title: "Zoo", artist: "Bob"),
            makeTrack(title: "Ant", artist: "Alice"),
            makeTrack(title: "Bar", artist: "Bob"),
        ]
        let vm = viewModel(with: tracks)
        let sorted = vm.sortedTracks(by: .artist)
        XCTAssertEqual(sorted.map { $0.title }, ["Ant", "Bar", "Zoo"])
    }

    func testSortByAlbumThenTrackNumber() {
        let tracks = [
            makeTrack(title: "Track 3", album: "A", trackNumber: 3),
            makeTrack(title: "Track 1", album: "A", trackNumber: 1),
            makeTrack(title: "Other",   album: "B", trackNumber: 1),
            makeTrack(title: "Track 2", album: "A", trackNumber: 2),
        ]
        let vm = viewModel(with: tracks)
        let sorted = vm.sortedTracks(by: .album)
        XCTAssertEqual(sorted.map { $0.title }, ["Track 1", "Track 2", "Track 3", "Other"])
    }

    func testSortIsCaseInsensitive() {
        let tracks = [
            makeTrack(title: "zebra"),
            makeTrack(title: "Apple"),
            makeTrack(title: "MANGO"),
        ]
        let vm = viewModel(with: tracks)
        let sorted = vm.sortedTracks(by: .title)
        XCTAssertEqual(sorted.map { $0.title.lowercased() }, ["apple", "mango", "zebra"])
    }

    // MARK: - Albums Tests

    func testAlbumsGroupsByAlbumAndAlbumArtist() {
        let tracks = [
            makeTrack(title: "T1", album: "Compilation", albumArtist: "VA"),
            makeTrack(title: "T2", album: "Compilation", albumArtist: "VA"),
            makeTrack(title: "T3", album: "Solo Album",  albumArtist: "Solo"),
        ]
        let vm = viewModel(with: tracks)
        XCTAssertEqual(vm.albums.count, 2)
    }

    func testAlbumTracksAreSortedByDiscAndTrackNumber() {
        let tracks = [
            makeTrack(title: "D1T2", album: "X", albumArtist: "A", trackNumber: 2, discNumber: 1),
            makeTrack(title: "D2T1", album: "X", albumArtist: "A", trackNumber: 1, discNumber: 2),
            makeTrack(title: "D1T1", album: "X", albumArtist: "A", trackNumber: 1, discNumber: 1),
        ]
        let vm = viewModel(with: tracks)
        let album = vm.albums.first!
        XCTAssertEqual(album.tracks.map { $0.title }, ["D1T1", "D1T2", "D2T1"])
    }

    func testAlbumArtworkPickedFromTracks() {
        let artworkData = Data([0xFF, 0xD8, 0xFF])  // fake JPEG header
        let tracks = [
            makeTrack(title: "WithArt", album: "X", albumArtist: "A", artworkData: artworkData),
            makeTrack(title: "NoArt",   album: "X", albumArtist: "A", artworkData: nil),
        ]
        let vm = viewModel(with: tracks)
        XCTAssertNotNil(vm.albums.first?.artworkData)
        XCTAssertEqual(vm.albums.first?.artworkData, artworkData)
    }

    func testAlbumArtistUsedForGrouping() {
        // Two tracks: same album name but different albumArtist → two albums
        let tracks = [
            makeTrack(title: "T1", artist: "A1", album: "Greatest Hits", albumArtist: "A1"),
            makeTrack(title: "T2", artist: "A2", album: "Greatest Hits", albumArtist: "A2"),
        ]
        let vm = viewModel(with: tracks)
        XCTAssertEqual(vm.albums.count, 2)
    }

    func testAlbumsSortedAlphabeticallyByTitle() {
        let tracks = [
            makeTrack(album: "Zephyr", albumArtist: "Z"),
            makeTrack(album: "Alpha",  albumArtist: "A"),
            makeTrack(album: "Middle", albumArtist: "M"),
        ]
        let vm = viewModel(with: tracks)
        XCTAssertEqual(vm.albums.map { $0.title }, ["Alpha", "Middle", "Zephyr"])
    }

    func testEmptyTracksProducesNoAlbums() {
        let vm = viewModel(with: [])
        XCTAssertEqual(vm.albums.count, 0)
    }

    func testAlbumStableIDConsistency() {
        let id1 = Album.stableID(title: "Dark Side", artist: "Pink Floyd")
        let id2 = Album.stableID(title: "Dark Side", artist: "Pink Floyd")
        XCTAssertEqual(id1, id2)
    }

    func testAlbumStableIDDifferentForDifferentAlbums() {
        let id1 = Album.stableID(title: "Album A", artist: "Artist X")
        let id2 = Album.stableID(title: "Album B", artist: "Artist X")
        XCTAssertNotEqual(id1, id2)
    }

    func testSortByAlbumWithDiscNumbers() {
        let tracks = [
            makeTrack(title: "Disc 2", album: "Set", trackNumber: 1, discNumber: 2),
            makeTrack(title: "Disc 1", album: "Set", trackNumber: 1, discNumber: 1),
        ]
        let vm = viewModel(with: tracks)
        let sorted = vm.sortedTracks(by: .album)
        XCTAssertEqual(sorted.first?.title, "Disc 1")
    }
}
