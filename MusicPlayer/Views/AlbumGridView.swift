import SwiftUI

struct AlbumGridView: View {
    @Environment(LibraryViewModel.self) private var libraryVM
    @Environment(PlayerService.self) private var playerService
    @State private var detailAlbum: Album? = nil

    private let columns = [GridItem(.adaptive(minimum: 160, maximum: 220), spacing: 16)]

    var body: some View {
        ZStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(libraryVM.albums) { album in
                        AlbumCardView(
                            album: album,
                            isPlaying: isAlbumPlaying(album),
                            onPlay: {
                                playerService.load(tracks: album.sortedTracks, startingAt: 0)
                                playerService.play()
                            },
                            onPause: { playerService.pause() }
                        )
                        .onTapGesture { detailAlbum = album }
                        .contextMenu {
                            Button("Play Now") {
                                playerService.load(tracks: album.sortedTracks, startingAt: 0)
                                playerService.play()
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.appBackground)
            .navigationTitle("Albums")

            if detailAlbum != nil {
                Color.black.opacity(0.5)
                    .ignoresSafeArea()
                    .onTapGesture { detailAlbum = nil }

                if let album = detailAlbum {
                    AlbumDetailView(album: album, onDismiss: { detailAlbum = nil })
                        .frame(width: 600, height: 560)
                        .shadow(color: .black.opacity(0.6), radius: 40, y: 10)
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                }
            }
        }
        .animation(.easeInOut(duration: 0.18), value: detailAlbum?.id)
    }

    private func isAlbumPlaying(_ album: Album) -> Bool {
        guard playerService.isPlaying,
              let track = playerService.currentTrack else { return false }
        return track.album.localizedCaseInsensitiveCompare(album.title) == .orderedSame &&
               track.albumArtist.localizedCaseInsensitiveCompare(album.artist) == .orderedSame
    }
}

struct AlbumCardView: View {
    let album: Album
    let isPlaying: Bool
    let onPlay: () -> Void
    let onPause: () -> Void
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .center) {
                artworkView
                    .frame(width: 160, height: 160)
                    .shadow(color: .black.opacity(0.5), radius: 8, y: 4)

                Button(action: isPlaying ? onPause : onPlay) {
                    ZStack {
                        Circle()
                            .fill(Color.black.opacity(0.5))
                            .frame(width: 52, height: 52)
                        Image(systemName: isPlaying ? "pause.fill" : "play.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(.white)
                    }
                }
                .buttonStyle(.plain)
                .opacity(isHovered ? 1 : 0)
                .animation(.easeInOut(duration: 0.15), value: isHovered)
            }
            .onHover { isHovered = $0 }

            Text(album.title)
                .font(.caption)
                .fontWeight(.semibold)
                .lineLimit(1)
                .foregroundStyle(.primary)

            Text(album.artist)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(width: 160)
    }

    @ViewBuilder
    private var artworkView: some View {
        if let data = album.artworkData, let img = NSImage(data: data) {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.appSurface)
                .overlay(Image(systemName: "music.note").font(.largeTitle).foregroundStyle(.secondary))
        }
    }
}
