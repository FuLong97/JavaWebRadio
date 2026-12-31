import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var favorites: FavoritesStore
    @Binding var selected: Station?
    @State private var filter = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Filter favorites by name, country, genre or codec", text: $filter)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .padding(10)
                .background(Theme.surface)
                .foregroundStyle(Theme.text)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            if visible.isEmpty {
                Spacer()
                Text(favorites.stations.isEmpty ? "Save stations with Add favorite." : "No favorites match your filter.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                List {
                    ForEach(visible) { station in
                        StationRowView(
                            station: station,
                            isSelected: selected?.key == station.key,
                            isFavorite: true,
                            isPlaying: player.current?.key == station.key && player.status == .playing
                        )
                        .contentShape(Rectangle())
                        .onTapGesture {
                            selected = station
                            player.play(station)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button("Remove", role: .destructive) {
                                if selected?.key == station.key { selected = nil }
                                favorites.remove(station)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }

            Button("Remove selected favorite") {
                if let selected {
                    favorites.remove(selected)
                    self.selected = nil
                }
            }
            .buttonStyle(SecondaryButtonStyle())
            .disabled(selected == nil || !(selected.map { favorites.contains($0) } ?? false))
        }
        .padding(16)
        .background(Theme.background)
    }

    private var visible: [Station] {
        favorites.filtered(by: filter)
    }
}
