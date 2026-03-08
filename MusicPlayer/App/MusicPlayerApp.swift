import SwiftUI

@main
struct MusicPlayerApp: App {

    @State private var libraryVM = LibraryViewModel()
    @State private var playerService = PlayerService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(libraryVM)
                .environment(playerService)
                .preferredColorScheme(.dark)
                .tint(.appAmber)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1100, height: 700)
    }
}
