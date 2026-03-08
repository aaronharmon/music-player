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

            Divider().opacity(0.3)
            PlayerBarView()
        }
        .background(Color.appBackground)
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    showFolderPicker = true
                } label: {
                    Label("Choose Folder", systemImage: "folder.badge.plus")
                }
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
                Task { await libraryVM.scan(folder: url) }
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
