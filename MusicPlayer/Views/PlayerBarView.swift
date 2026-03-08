import SwiftUI

struct PlayerBarView: View {
    @Environment(PlayerService.self) private var playerService


    var body: some View {
        ZStack {
            Color.appBackground
            Color.white.opacity(0.04)

            VStack(spacing: 8) {
                // Controls row — ZStack keeps playback buttons truly centered
                ZStack {
                    // Playback buttons — absolutely centered
                    HStack(spacing: 22) {
                        Button(action: playerService.toggleShuffle) {
                            Image(systemName: "shuffle")
                                .foregroundStyle(playerService.isShuffled ? Color.appAmber : Color(white: 0.5))
                        }
                        .buttonStyle(.plain)

                        Button(action: playerService.skipBack) {
                            Image(systemName: "backward.fill")
                                .foregroundStyle(hasTrack ? Color(white: 0.85) : Color(white: 0.3))
                        }
                        .buttonStyle(.plain)
                        .disabled(!hasTrack)

                        Button(action: playerService.togglePlayPause) {
                            Image(systemName: playerService.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(hasTrack ? Color(white: 0.95) : Color(white: 0.3))
                        }
                        .buttonStyle(.plain)
                        .disabled(!hasTrack)

                        Button(action: playerService.skipForward) {
                            Image(systemName: "forward.fill")
                                .foregroundStyle(hasTrack ? Color(white: 0.85) : Color(white: 0.3))
                        }
                        .buttonStyle(.plain)
                        .disabled(!hasTrack)

                        Button(action: playerService.cycleRepeat) {
                            Image(systemName: repeatIcon)
                                .foregroundStyle(playerService.repeatMode == .none ? Color(white: 0.5) : Color.appAmber)
                        }
                        .buttonStyle(.plain)
                    }
                    .font(.system(size: 16))

                    // Left and right groups laid over the top
                    HStack {
                        HStack(spacing: 12) {
                            artworkView
                                .frame(width: 44, height: 44)
                                .cornerRadius(5)
                                .shadow(color: .black.opacity(0.5), radius: 6, y: 3)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(playerService.currentTrack?.title ?? "Not Playing")
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(playerService.currentTrack != nil ? Color.appAmber : Color.primary)
                                    .lineLimit(1)
                                Text(playerService.currentTrack?.artist ?? "")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color(white: 0.7))
                                    .lineLimit(1)
                            }
                            .frame(width: 150, alignment: .leading)
                        }

                        Spacer()

                        HStack(spacing: 6) {
                            Image(systemName: "speaker.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(Color(white: 0.4))
                            AmberSlider(value: Binding(
                                get: { Double(playerService.volume) },
                                set: { playerService.volume = Float($0) }
                            ))
                            .frame(width: 90)
                            Image(systemName: "speaker.wave.3.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(Color(white: 0.4))
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .frame(height: 44)

                // Seek bar — centered under the playback buttons
                VStack(spacing: 3) {
                    AmberSlider(value: Binding(
                        get: { playerService.duration > 0 ? playerService.currentTime / playerService.duration : 0 },
                        set: { playerService.seek(to: $0 * playerService.duration) }
                    ))
                    .disabled(!hasTrack)
                    HStack {
                        Text(formatTime(playerService.currentTime))
                        Spacer()
                        Text(formatTime(playerService.duration))
                    }
                    .font(.system(size: 10))
                    .foregroundStyle(hasTrack ? Color(white: 0.45) : Color(white: 0.25))
                }
                .frame(width: 340)
            }
            .padding(.vertical, 10)
        }
        .frame(height: 96)
    }

    private var hasTrack: Bool { playerService.currentTrack != nil }

    private var repeatIcon: String {
        playerService.repeatMode == .one ? "repeat.1" : "repeat"
    }

    @ViewBuilder
    private var artworkView: some View {
        if let data = playerService.currentTrack?.artworkData,
           let img = NSImage(data: data) {
            Image(nsImage: img)
                .resizable()
                .aspectRatio(contentMode: .fill)
        } else {
            Rectangle()
                .fill(Color.appSurface)
                .overlay(Image(systemName: "music.note").foregroundStyle(Color(white: 0.4)))
        }
    }

    private func formatTime(_ t: TimeInterval) -> String {
        guard t > 0 else { return "0:00" }
        let m = Int(t) / 60, s = Int(t) % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Amber Slider

struct AmberSlider: View {
    @Binding var value: Double
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let thumbX = max(0, min(w, value * w))

            ZStack(alignment: .leading) {
                // Track background
                Capsule()
                    .fill(Color.white.opacity(0.1))
                    .frame(height: 4)

                if isEnabled {
                    // Gradient fill — spans full width, masked to filled portion
                    Capsule()
                        .fill(LinearGradient(
                            colors: [.appAmberDark, .appAmber],
                            startPoint: .leading,
                            endPoint: .trailing
                        ))
                        .frame(width: w, height: 4)
                        .mask(
                            HStack(spacing: 0) {
                                Rectangle().frame(width: max(thumbX, 2))
                                Spacer(minLength: 0)
                            }
                        )

                    // Glow behind thumb
                    Circle()
                        .fill(Color.appAmber.opacity(0.4))
                        .frame(width: 16, height: 16)
                        .blur(radius: 3)
                        .offset(x: thumbX - 8)

                    // Thumb
                    Circle()
                        .fill(Color.appAmber)
                        .frame(width: 11, height: 11)
                        .shadow(color: .appAmber.opacity(0.6), radius: 2)
                        .offset(x: thumbX - 5.5)
                }
            }
            .frame(height: 20)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard isEnabled else { return }
                        value = max(0, min(1, drag.location.x / w))
                    }
            )
        }
        .frame(height: 20)
    }
}
