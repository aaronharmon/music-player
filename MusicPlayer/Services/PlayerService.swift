import Foundation
import AVFoundation
import Observation

@Observable
final class PlayerService {

    var currentTrack: Track? = nil
    var isPlaying: Bool = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var repeatMode: RepeatMode = .none
    var isShuffled: Bool = false
    var volume: Float = 1.0 {
        didSet { player.volume = volume }
    }

    private var player: AVPlayer = AVPlayer()
    private var queue: [Track] = []
    private var effectiveQueue: [Track] = []
    private var currentQueueIndex: Int = 0
    private var timeObserver: Any? = nil
    private var endObserver: Any? = nil

    init() {
        setupTimeObserver()
        setupEndObserver()
    }

    deinit {
        if let observer = timeObserver {
            player.removeTimeObserver(observer)
        }
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - Queue Management

    func load(tracks: [Track], startingAt index: Int = 0) {
        queue = tracks
        effectiveQueue = isShuffled ? tracks.shuffled() : tracks
        currentQueueIndex = index
        playTrack(at: currentQueueIndex)
    }

    func play() {
        player.play()
        isPlaying = true
    }

    func pause() {
        player.pause()
        isPlaying = false
    }

    func togglePlayPause() {
        if isPlaying { pause() } else { play() }
    }

    func skipForward() {
        let next = currentQueueIndex + 1
        if next < effectiveQueue.count {
            currentQueueIndex = next
            playTrack(at: currentQueueIndex)
            play()
        } else if repeatMode == .all {
            currentQueueIndex = 0
            playTrack(at: currentQueueIndex)
            play()
        }
    }

    func skipBack() {
        if currentTime > 3 {
            seek(to: 0)
            return
        }
        let prev = currentQueueIndex - 1
        if prev >= 0 {
            currentQueueIndex = prev
            playTrack(at: currentQueueIndex)
            play()
        }
    }

    func seek(to time: TimeInterval) {
        let cmTime = CMTime(seconds: time, preferredTimescale: 1000)
        player.seek(to: cmTime)
        currentTime = time
    }

    func toggleShuffle() {
        isShuffled.toggle()
        if isShuffled {
            effectiveQueue = queue.shuffled()
            // Keep current track at the front of the shuffled queue
            if let current = currentTrack,
               let idx = effectiveQueue.firstIndex(where: { $0.id == current.id }) {
                effectiveQueue.swapAt(0, idx)
                currentQueueIndex = 0
            }
        } else {
            effectiveQueue = queue
            if let current = currentTrack,
               let idx = effectiveQueue.firstIndex(where: { $0.id == current.id }) {
                currentQueueIndex = idx
            }
        }
    }

    func cycleRepeat() {
        switch repeatMode {
        case .none: repeatMode = .all
        case .all:  repeatMode = .one
        case .one:  repeatMode = .none
        }
    }

    // MARK: - Private

    private func playTrack(at index: Int) {
        guard index < effectiveQueue.count else { return }
        let track = effectiveQueue[index]
        currentTrack = track
        duration = track.duration
        currentTime = 0
        let item = AVPlayerItem(url: track.url)
        player.replaceCurrentItem(with: item)
    }

    private func handleTrackEnded() {
        switch repeatMode {
        case .one:
            seek(to: 0)
            play()
        case .all:
            let next = currentQueueIndex + 1
            currentQueueIndex = next < effectiveQueue.count ? next : 0
            playTrack(at: currentQueueIndex)
            play()
        case .none:
            let next = currentQueueIndex + 1
            if next < effectiveQueue.count {
                currentQueueIndex = next
                playTrack(at: currentQueueIndex)
                play()
            } else {
                isPlaying = false
            }
        }
    }

    private func setupTimeObserver() {
        let interval = CMTime(seconds: 0.5, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self else { return }
            self.currentTime = time.seconds
        }
    }

    private func setupEndObserver() {
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.handleTrackEnded()
        }
    }
}
