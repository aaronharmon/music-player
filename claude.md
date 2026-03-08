# Music Player — Claude Instructions

## Project Overview
A native Mac desktop music player app built with SwiftUI. Aesthetic goal: high-end HiFi system — brushed metal, glass, dark mode noir. Highlight album artwork prominently.

## Tech Stack
- **Platform:** macOS (desktop)
- **UI:** SwiftUI
- **Audio:** AVFoundation
- **Metadata:** ID3 tags / CoreAudio metadata (via AVAsset / ID3TagEditor or similar)
- **Testing:** XCTest (unit tests), Swift Testing framework where applicable

## Key Features
- Point app at a folder (default: `~/Music`)
- Song list view with sort by artist, album, or song name
- Album list view; tap album → song list for that album
- Play/pause, skip forward, skip back, shuffle, repeat, repeat-one
- Play full album from beginning to end
- Support many audio formats (mp3, m4a, flac, aiff, wav, ogg, etc.)
- Read ID3 / metadata tags for all sorting/display features
- Album artwork display

## Data Model (defined before writing code)
```
Track {
  id: UUID
  url: URL
  title: String
  artist: String
  albumArtist: String
  album: String
  trackNumber: Int?
  discNumber: Int?
  duration: TimeInterval
  artwork: Data?        // raw image bytes from tag
  genre: String?
  year: Int?
}

Album {
  id: UUID
  title: String
  artist: String        // albumArtist preferred
  artwork: Data?
  tracks: [Track]       // sorted by disc/track number
}
```

## Process Rules (MUST follow)
1. **Plan before writing code** — define data model and architecture first.
2. **Write tests before writing implementation code.** Tests live in `MusicPlayerTests/`.
3. **Write code until tests pass.**
4. **Work in small increments — one feature at a time.**
5. Ask before committing or pushing.

## Project Structure (target)
```
MusicPlayer/
  App/
    MusicPlayerApp.swift
  Models/
    Track.swift
    Album.swift
  Services/
    LibraryScanner.swift    # scans folder, reads metadata
    PlayerService.swift     # wraps AVAudioPlayer / AVQueuePlayer
  ViewModels/
    LibraryViewModel.swift
    PlayerViewModel.swift
  Views/
    ContentView.swift
    AlbumListView.swift
    TrackListView.swift
    PlayerControlsView.swift
    AlbumDetailView.swift
MusicPlayerTests/
  LibraryScannerTests.swift
  PlayerServiceTests.swift
  LibraryViewModelTests.swift
```
