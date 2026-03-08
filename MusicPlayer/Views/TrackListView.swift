import SwiftUI

struct TrackListView: View {
    let tracks: [Track]
    var showAlbumColumn: Bool = true
    @Environment(PlayerService.self) private var playerService
    @State private var selectedID: Track.ID? = nil

    var body: some View {
        Group {
            if showAlbumColumn {
                fullTable
            } else {
                compactTable
            }
        }
        .onChange(of: selectedID) { _, newID in
            guard let id = newID,
                  let idx = tracks.firstIndex(where: { $0.id == id }) else { return }
            playerService.load(tracks: tracks, startingAt: idx)
            playerService.play()
        }
    }

    private var fullTable: some View {
        Table(tracks, selection: $selectedID) {
            TableColumn("#") { track in
                trackNumberOrIndicator(track)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(30)
            TableColumn("Title") { track in
                Text(track.title)
                    .fontWeight(isPlaying(track) ? .semibold : .regular)
            }
            TableColumn("Artist") { track in
                Text(track.artist).foregroundStyle(.secondary)
            }
            TableColumn("Album") { track in
                Text(track.album).foregroundStyle(.secondary)
            }
            TableColumn("Duration") { track in
                Text(formatDuration(track.duration))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(60)
        }
    }

    private var compactTable: some View {
        Table(tracks, selection: $selectedID) {
            TableColumn("#") { track in
                trackNumberOrIndicator(track)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(30)
            TableColumn("Title") { track in
                Text(track.title)
                    .fontWeight(isPlaying(track) ? .semibold : .regular)
            }
            TableColumn("Artist") { track in
                Text(track.artist).foregroundStyle(.secondary)
            }
            TableColumn("Duration") { track in
                Text(formatDuration(track.duration))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(60)
        }
    }

    @ViewBuilder
    private func trackNumberOrIndicator(_ track: Track) -> some View {
        if isPlaying(track) {
            Image(systemName: "speaker.wave.2.fill")
                .foregroundStyle(Color.appAmber)
                .font(.system(size: 11))
        } else {
            Text(track.trackNumber.map(String.init) ?? "—")
                .foregroundStyle(.secondary)
        }
    }

    private func isPlaying(_ track: Track) -> Bool {
        playerService.currentTrack?.id == track.id
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        guard seconds > 0 else { return "—" }
        let m = Int(seconds) / 60
        let s = Int(seconds) % 60
        return String(format: "%d:%02d", m, s)
    }
}
