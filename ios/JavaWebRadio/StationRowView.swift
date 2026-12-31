import SwiftUI

struct StationRowView: View {
    let station: Station
    let isSelected: Bool
    let isFavorite: Bool
    let isPlaying: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(station.name)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(Theme.text)
                    .lineLimit(2)
                Text(station.details.isEmpty ? "Saved station" : station.details)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(2)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                if isPlaying {
                    Image(systemName: "waveform")
                        .foregroundStyle(Theme.accent)
                }
                if isFavorite {
                    Image(systemName: "heart.fill")
                        .foregroundStyle(Theme.accent)
                        .font(.system(size: 12))
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 10)
        .background(isSelected ? Theme.selected : Theme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .listRowBackground(Theme.background)
        .listRowSeparator(.hidden)
    }
}
