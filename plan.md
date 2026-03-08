# Music Player — Roadmap

## Completed

### Phase 1 ✅
Models (Track, Album), LibraryScanner, BookmarkService, LibraryViewModel, PlayerService stubs, 23 tests passing.

### Phase 2 ✅
Full UI + wired playback.
- AVPlayer single-item queue, notification-driven auto-advance
- Repeat-one / repeat-all / shuffle
- Volume slider
- Click-to-play from AlbumGridView (hover overlay), TrackListView (Table selection), AlbumDetailView (AlbumTrackRow)
- Vacuum Tube Amber accent (#FF8C00) with gradient AmberSlider + glow thumb
- Blurred artwork background in AlbumDetailView
- Dark scheme, AppColors semantic palette (appBackground, appSurface, appAmber, appAmberDark)
- Space-bar play/pause, toolbar Choose Folder button
- Scanner: bounded concurrency (8 sliding-window workers) + AsyncStream progressive loading

---

## Phase 3 — Up Next

### High priority
- **Search / filter bar** — live filter in Songs and Albums views by title/artist/album
- **Scan progress indicator** — progress bar or spinner during library scan (`isScanning` already on LibraryViewModel)
- **Now Playing fullscreen view** — large artwork, track info, animated EQ bars or waveform, close gesture

### Medium priority
- **Persistent playback state** — save last-played track URL + position to UserDefaults, restore on launch
- **Queue view** — slide-out panel showing current play queue, drag to reorder
- **Recently played** — simple list of last N tracks

### Lower priority
- **Waveform scrubber** — replace seek slider with rendered waveform (requires offline decode pass via AVAudioFile)
- **Equalizer** — 5-band EQ via AVAudioEngine inserted between player and output
- **Album sort options** — by year, artist, recently added (in addition to current alphabetical)
- **Mini-player window** — compact ~100×60pt floating window for when main window is hidden

---

## Known issues / polish
- `albums` is a computed property on LibraryViewModel — re-sorts on every SwiftUI access; memoize when library grows large
- No cancellation of in-flight stream scan when user picks a new folder mid-scan; old batch results can briefly appear
- `TrackListView.selectedID` persists after navigating away; should reset when the `tracks` prop changes
- AlbumDetailView dismiss (overlay tap) doesn't handle keyboard Escape
