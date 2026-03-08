import SwiftUI

struct ContentView: View {
    @Environment(LibraryViewModel.self) private var libraryVM
    @Environment(PlayerService.self) private var playerService

    @State private var selectedSidebar: SidebarItem = .albums
    @State private var showFolderPicker = false

    var body: some View {
        VStack(spacing: 0) {
            NavigationSplitView {
                SidebarView(selection: $selectedSidebar)
            } detail: {
                switch selectedSidebar {
                case .albums:
                    AlbumGridView()
                case .songs:
                    TrackListView(tracks: libraryVM.sortedTracks(by: .title))
                }
            }
            PlayerBarView()
        }
        .background(Color.appBackground)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    Task { await libraryVM.refresh() }
                } label: {
                    if libraryVM.isScanning {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Refresh Library", systemImage: "arrow.clockwise")
                    }
                }
                .disabled(libraryVM.isScanning || libraryVM.currentFolder == nil)
                .help("Refresh Library")
            }
            ToolbarItem(placement: .automatic) {
                Button {
                    showFolderPicker = true
                } label: {
                    Label("Choose Folder", systemImage: "folder.badge.plus")
                }
                .help("Choose Music Folder")
            }
        }
        .onKeyPress(.space) {
            playerService.togglePlayPause()
            return .handled
        }
        .onAppear {
            let bookmark = BookmarkService()
            if let url = bookmark.resolveBookmark() {
                _ = url.startAccessingSecurityScopedResource()
                if !libraryVM.loadCached(folder: url) {
                    Task { await libraryVM.scan(folder: url) }
                }
            } else {
                showFolderPicker = true
            }
        }
        .fileImporter(
            isPresented: $showFolderPicker,
            allowedContentTypes: [.folder]
        ) { result in
            guard case .success(let url) = result else { return }
            _ = url.startAccessingSecurityScopedResource()
            try? BookmarkService().saveBookmark(for: url)
            Task { await libraryVM.scan(folder: url) }
        }
    }
}

enum SidebarItem: String, CaseIterable, Identifiable {
    case albums = "Albums"
    case songs  = "Songs"
    var id: String { rawValue }
}

struct ScanBar: View {
    let isScanning: Bool

    var body: some View {
        ZStack {
            Color.white.opacity(0.1)
            if isScanning {
                TimelineView(.animation) { timeline in
                    Canvas { ctx, size in
                        let t = timeline.date.timeIntervalSinceReferenceDate
                        let phase = CGFloat(t.truncatingRemainder(dividingBy: 1.4) / 1.4)
                        let barW = size.width * 0.35
                        let x = (size.width + barW) * phase - barW
                        ctx.fill(
                            Path(CGRect(x: x, y: 0, width: barW, height: size.height)),
                            with: .linearGradient(
                                Gradient(stops: [
                                    .init(color: .clear, location: 0),
                                    .init(color: Color.appAmber, location: 0.5),
                                    .init(color: .clear, location: 1)
                                ]),
                                startPoint: CGPoint(x: x, y: 0),
                                endPoint: CGPoint(x: x + barW, y: 0)
                            )
                        )
                    }
                }
            }
        }
        .frame(height: 2)
        .animation(.easeInOut(duration: 0.3), value: isScanning)
    }
}
