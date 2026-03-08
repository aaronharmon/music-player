import XCTest
import AVFoundation
@testable import MusicPlayer

final class LibraryScannerTests: XCTestCase {

    private var tempDir: URL!

    override func setUp() async throws {
        try await super.setUp()
        tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: tempDir)
        try await super.tearDown()
    }

    // MARK: - Helpers

    /// Create a minimal valid WAV file (44 bytes: 44-byte header, 0 data samples).
    private func makeSilentWAV(at url: URL) throws {
        var header = Data(count: 44)
        header.withUnsafeMutableBytes { ptr in
            let p = ptr.baseAddress!.assumingMemoryBound(to: UInt8.self)
            // RIFF chunk
            "RIFF".utf8.enumerated().forEach { p[$0.offset] = $0.element }
            // ChunkSize = 36 + 0 data bytes
            let chunkSize: UInt32 = 36
            withUnsafeBytes(of: chunkSize.littleEndian) { b in
                b.enumerated().forEach { p[4 + $0.offset] = $0.element }
            }
            "WAVE".utf8.enumerated().forEach { p[8 + $0.offset] = $0.element }
            // fmt sub-chunk
            "fmt ".utf8.enumerated().forEach { p[12 + $0.offset] = $0.element }
            let subChunk1Size: UInt32 = 16
            withUnsafeBytes(of: subChunk1Size.littleEndian) { b in
                b.enumerated().forEach { p[16 + $0.offset] = $0.element }
            }
            let audioFormat: UInt16 = 1     // PCM
            withUnsafeBytes(of: audioFormat.littleEndian) { b in
                b.enumerated().forEach { p[20 + $0.offset] = $0.element }
            }
            let numChannels: UInt16 = 1
            withUnsafeBytes(of: numChannels.littleEndian) { b in
                b.enumerated().forEach { p[22 + $0.offset] = $0.element }
            }
            let sampleRate: UInt32 = 44100
            withUnsafeBytes(of: sampleRate.littleEndian) { b in
                b.enumerated().forEach { p[24 + $0.offset] = $0.element }
            }
            let byteRate: UInt32 = 88200    // sampleRate * numChannels * bitsPerSample/8
            withUnsafeBytes(of: byteRate.littleEndian) { b in
                b.enumerated().forEach { p[28 + $0.offset] = $0.element }
            }
            let blockAlign: UInt16 = 2
            withUnsafeBytes(of: blockAlign.littleEndian) { b in
                b.enumerated().forEach { p[32 + $0.offset] = $0.element }
            }
            let bitsPerSample: UInt16 = 16
            withUnsafeBytes(of: bitsPerSample.littleEndian) { b in
                b.enumerated().forEach { p[34 + $0.offset] = $0.element }
            }
            // data sub-chunk
            "data".utf8.enumerated().forEach { p[36 + $0.offset] = $0.element }
            let subChunk2Size: UInt32 = 0
            withUnsafeBytes(of: subChunk2Size.littleEndian) { b in
                b.enumerated().forEach { p[40 + $0.offset] = $0.element }
            }
        }
        try header.write(to: url)
    }

    // MARK: - Tests

    func testScanEmptyFolder() async throws {
        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.count, 0)
    }

    func testScanIgnoresNonAudioFiles() async throws {
        let textFile = tempDir.appendingPathComponent("readme.txt")
        try "hello".write(to: textFile, atomically: true, encoding: .utf8)

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.count, 0)
    }

    func testScanFindsWAVFile() async throws {
        let wavURL = tempDir.appendingPathComponent("test.wav")
        try makeSilentWAV(at: wavURL)

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.count, 1)
    }

    func testScanUsesFilenameAsTitleFallback() async throws {
        let wavURL = tempDir.appendingPathComponent("my-song.wav")
        try makeSilentWAV(at: wavURL)

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.first?.title, "my-song")
    }

    func testScanRecursive() async throws {
        let subDir = tempDir.appendingPathComponent("subfolder", isDirectory: true)
        try FileManager.default.createDirectory(at: subDir, withIntermediateDirectories: true)
        try makeSilentWAV(at: subDir.appendingPathComponent("nested.wav"))

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.count, 1)
        XCTAssertEqual(tracks.first?.title, "nested")
    }

    func testScanMultipleFiles() async throws {
        for i in 1...3 {
            try makeSilentWAV(at: tempDir.appendingPathComponent("track\(i).wav"))
        }

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.count, 3)
    }

    func testTrackHasValidURL() async throws {
        let wavURL = tempDir.appendingPathComponent("song.wav")
        try makeSilentWAV(at: wavURL)

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertEqual(tracks.first?.url, wavURL)
    }

    func testTrackHasUniqueIDs() async throws {
        for i in 1...3 {
            try makeSilentWAV(at: tempDir.appendingPathComponent("t\(i).wav"))
        }

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        let ids = Set(tracks.map { $0.id })
        XCTAssertEqual(ids.count, 3, "All track IDs should be unique")
    }

    func testSupportedExtensionsIncludesCommonFormats() {
        let supported = LibraryScanner.supportedExtensions
        XCTAssertTrue(supported.contains("mp3"))
        XCTAssertTrue(supported.contains("m4a"))
        XCTAssertTrue(supported.contains("flac"))
        XCTAssertTrue(supported.contains("wav"))
        XCTAssertTrue(supported.contains("aiff"))
    }

    func testDurationIsNonNegative() async throws {
        let wavURL = tempDir.appendingPathComponent("silence.wav")
        try makeSilentWAV(at: wavURL)

        let scanner = LibraryScanner()
        let tracks = try await scanner.scan(folder: tempDir)
        XCTAssertGreaterThanOrEqual(tracks.first?.duration ?? -1, 0)
    }
}
