import SwiftUI

struct PlayerBarView: View {
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var favorites: FavoritesStore
    let selected: Station?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(player.current?.name ?? selected?.name ?? "Choose a station")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Theme.text)
                .lineLimit(2)
            Text(player.status.label)
                .font(.system(size: 12))
                .foregroundStyle(Theme.muted)

            HStack(spacing: 10) {
                Button("Play") {
                    if let station = selected ?? player.current {
                        player.play(station)
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(selected == nil && player.current == nil)

                Button("Stop") {
                    player.stop()
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(!player.status.isActive && player.status != .ended && !isFailed)

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                Button(favoriteTitle) {
                    if let station = selected ?? player.current {
                        favorites.toggle(station)
                    }
                }
                .buttonStyle(SecondaryButtonStyle())
                .disabled(selected == nil && player.current == nil)

                if player.status == .ended || isFailed {
                    Button("Retry") {
                        player.retry()
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }

                Spacer(minLength: 0)
            }

            HStack(spacing: 10) {
                Text("Volume")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                Slider(value: $player.volume, in: 0...1)
                    .tint(Theme.accent)
                Text("\(Int((player.volume * 100).rounded()))%")
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(Theme.muted)
                    .frame(width: 40, alignment: .trailing)
            }
        }
        .padding(16)
        .background(Theme.surface)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Theme.border)
                .frame(height: 1)
        }
    }

    private var favoriteTitle: String {
        let target = selected ?? player.current
        if let target, favorites.contains(target) {
            return "Remove favorite"
        }
        return "Add favorite"
    }

    private var isFailed: Bool {
        if case .failed = player.status { return true }
        return false
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(Color(red: 0x10 / 255, green: 0x1c / 255, blue: 0x24 / 255))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Theme.accent.opacity(configuration.isPressed ? 0.8 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .opacity(isEnabled ? 1 : 0.45)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(Theme.text)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Theme.surfaceHover.opacity(configuration.isPressed ? 0.7 : 1))
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .opacity(isEnabled ? 1 : 0.45)
    }
}
