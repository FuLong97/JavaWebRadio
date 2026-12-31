import SwiftUI

struct DiscoverView: View {
    @EnvironmentObject private var player: RadioPlayer
    @EnvironmentObject private var favorites: FavoritesStore
    @Binding var selected: Station?

    @State private var name = ""
    @State private var country = ""
    @State private var genre = ""
    @State private var results: [Station] = []
    @State private var statusText = "Search by name, country or genre to start listening."
    @State private var isSearching = false
    @State private var canRetry = false
    @State private var lastQuery = StationQuery()
    @State private var searchTask: Task<Void, Never>?
    @State private var searchVersion = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            searchField("Name, e.g. Jazz FM", text: $name)
            HStack(spacing: 10) {
                searchField("Country", text: $country)
                searchField("Genre", text: $genre)
            }
            Button("Search") { submit() }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(currentQuery.isEmpty || isSearching)
                .frame(maxWidth: .infinity, alignment: .trailing)

            HStack {
                Text(statusText)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted)
                Spacer()
                if canRetry {
                    Button("Retry") { search(lastQuery) }
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                }
            }

            if results.isEmpty {
                Spacer()
                Text(placeholder)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                List(results) { station in
                    StationRowView(
                        station: station,
                        isSelected: selected?.key == station.key,
                        isFavorite: favorites.contains(station),
                        isPlaying: player.current?.key == station.key && player.status == .playing
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        selected = station
                        player.play(station)
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .padding(16)
        .background(Theme.background)
        .scrollDismissesKeyboard(.interactively)
    }

    private var currentQuery: StationQuery {
        StationQuery(name: name, country: country, genre: genre)
    }

    private var placeholder: String {
        if isSearching { return "Finding stations…" }
        if canRetry { return "Could not load stations. Retry search." }
        if lastQuery.isEmpty { return "Search for a station above." }
        return "No stations found. Try another name, country or genre."
    }

    private func searchField(_ prompt: String, text: Binding<String>) -> some View {
        TextField(prompt, text: text)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(10)
            .background(Theme.surface)
            .foregroundStyle(Theme.text)
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .submitLabel(.search)
            .onSubmit(submit)
    }

    private func submit() {
        let query = currentQuery
        guard !query.isEmpty else { return }
        search(query)
    }

    private func search(_ query: StationQuery) {
        lastQuery = query
        searchVersion += 1
        let version = searchVersion
        searchTask?.cancel()
        results = []
        isSearching = true
        canRetry = false
        statusText = "Searching…"
        searchTask = Task {
            do {
                let stations = try await RadioBrowserAPI.shared.search(query)
                guard !Task.isCancelled, version == searchVersion else { return }
                results = stations
                isSearching = false
                statusText = "\(stations.count) stations found"
            } catch is CancellationError {
                return
            } catch {
                guard !Task.isCancelled, version == searchVersion else { return }
                isSearching = false
                canRetry = true
                statusText = "Search unavailable. Check your connection."
            }
        }
    }
}
