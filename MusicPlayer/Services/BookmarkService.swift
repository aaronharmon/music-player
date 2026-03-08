import Foundation

/// Persists a security-scoped bookmark for a user-selected folder across app launches.
final class BookmarkService {

    private let userDefaultsKey = "MusicPlayer.musicFolderBookmark"

    /// Save a security-scoped bookmark for the given URL to UserDefaults.
    func saveBookmark(for url: URL) throws {
        let data = try url.bookmarkData(
            options: .withSecurityScope,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        UserDefaults.standard.set(data, forKey: userDefaultsKey)
    }

    /// Resolve and return the previously saved folder URL, starting resource access.
    /// Returns nil if no bookmark is stored or it cannot be resolved.
    func resolveBookmark() -> URL? {
        guard let data = UserDefaults.standard.data(forKey: userDefaultsKey) else {
            return nil
        }
        var isStale = false
        guard let url = try? URL(
            resolvingBookmarkData: data,
            options: .withSecurityScope,
            relativeTo: nil,
            bookmarkDataIsStale: &isStale
        ) else { return nil }

        if isStale {
            // Attempt to refresh the stale bookmark
            try? saveBookmark(for: url)
        }

        return url
    }

    func clearBookmark() {
        UserDefaults.standard.removeObject(forKey: userDefaultsKey)
    }
}
