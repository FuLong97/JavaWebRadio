import SwiftUI

@main
struct JavaWebRadioApp: App {
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var player = RadioPlayer()

    init() {
        RadioPlayer.configureAudioSession()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(favorites)
                .environmentObject(player)
                .preferredColorScheme(.dark)
        }
    }
}
