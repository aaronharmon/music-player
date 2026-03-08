import Foundation

enum RepeatMode: String, Codable, CaseIterable {
    case none
    case all
    case one
}

struct PlaybackState {
    var isPlaying: Bool = false
    var repeatMode: RepeatMode = .none
    var isShuffled: Bool = false
    var currentIndex: Int? = nil
}
