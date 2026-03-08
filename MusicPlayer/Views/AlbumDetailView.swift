import SwiftUI

struct AlbumDetailView: View {
    let album: Album
    var onDismiss: () -> Void = {}
    @Environment(PlayerService.self) private var playerService

    var body: some View {
        ZStack {
            // Full-bleed blurred artwork background
            blurredBackground

            VStack(spacing: 0) {
                // Hero header
                HStack(alignment: .top, spacing: 24) {
                    artworkHero
                        .frame(width: 220, height: 220)
                        .clipped()
                        .cornerRadius(12)
                        .shadow(color: .black.opacity(0.6), radius: 20, y: 8)

                    VStack(alignment: .leading, spacing: 10) {
                        Text(album.title)
                            .font(.title)
                            .fontWeight(.bold)
                        Text(album.artist)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                        Text("\(album.sortedTracks.count) tracks")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Spacer(minLength: 0)
                        Button {
                            playerService.load(tracks: album.sortedTracks, startingAt: 0)
                            playerService.play()
                            onDismiss()
                        } label: {
                            Text("Play Album")
                                .foregroundStyle(.black)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, minHeight: 220, maxHeight: 220, alignment: .topLeading)
                }
                .padding(24)
                .padding(.top, 24)

                Divider().opacity(0.3)

                // Track list
                List {
                    ForEach(Array(album.sortedTracks.enumerated()), id: \.element.id) { index, track in
                        AlbumTrackRow(
                            track: track,
                            index: index,
                            isPlaying: playerService.currentTrack?.id == track.id
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            playerService.load(tracks: album.sortedTracks, startingAt: index)
                            playerService.play()
                        }
                        .listRowBackground(Color.clear)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .frame(minWidth: 560, minHeight: 500)
    }

    @ViewBuilder
    private var blurredBackground: some View {
        if let data = album.artworkData, let img = NSImage(data: data) {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .blur(radius: 40)
                .ignoresSafeArea()
                .overlay(Color.black.opacity(0.65))
        } else {
            Color.appBackground
                .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private var artworkHero: some View {
        if let data = album.artworkData, let img = NSImage(data: data) {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.appSurface)
                .overlay(Image(systemName: "music.note").font(.system(size: 48)).foregroundStyle(.secondary))
        }
    }
}

struct AlbumTrackRow: View {
    let track: Track
    let index: Int
    let isPlaying: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Leading: playing indicator or track number
            Group {
                if isPlaying {
                    Image(systemName: "speaker.wave.2.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.appAmber)
                } else {
                    Text(track.trackNumber.map(String.init) ?? "\(index + 1)")
                        .font(.system(size: 13))
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(width: 24, alignment: .trailing)

            // Title
            VStack(alignment: .leading, spacing: 2) {
                Text(track.title)
                    .font(.system(size: 14, weight: isPlaying ? .semibold : .regular))
                    .foregroundStyle(isPlaying ? Color.appAmber : Color.primary)
                    .lineLimit(1)
                if !track.artist.isEmpty {
                    Text(track.artist)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Duration
            Text(formatDuration(track.duration))
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        guard seconds > 0 else { return "—" }
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d:%02d", m, s)
    }
}
