import SwiftUI

struct ContentView: View {
    @State private var tab = 0
    @State private var selectedSearch: Station?
    @State private var selectedFavorite: Station?

    var body: some View {
        VStack(spacing: 0) {
            header
            Picker("Section", selection: $tab) {
                Text("Discover").tag(0)
                Text("Favorites").tag(1)
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)

            Group {
                if tab == 0 {
                    DiscoverView(selected: $selectedSearch)
                } else {
                    FavoritesView(selected: $selectedFavorite)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            PlayerBarView(selected: tab == 1 ? selectedFavorite : selectedSearch)
        }
        .background(Theme.background.ignoresSafeArea())
        .tint(Theme.accent)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("JavaWebRadio")
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Theme.text)
            Text("Find your next favorite station.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
}

#Preview {
    ContentView()
        .environmentObject(FavoritesStore())
        .environmentObject(RadioPlayer())
        .preferredColorScheme(.dark)
}
