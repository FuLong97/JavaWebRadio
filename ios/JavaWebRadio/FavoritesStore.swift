import Foundation

@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var stations: [Station] = []

    private let fileURL: URL
    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }()

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            let directory = folder.appendingPathComponent("JavaWebRadio", isDirectory: true)
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            self.fileURL = directory.appendingPathComponent("favorites.json")
        }
        load()
    }

    func contains(_ station: Station) -> Bool {
        saved(station) != nil
    }

    func toggle(_ station: Station) {
        if let existing = saved(station) {
            stations.removeAll { $0.key == existing.key || $0.url == existing.url }
        } else {
            stations.append(station)
        }
        save()
    }

    func remove(_ station: Station) {
        stations.removeAll { $0.key == station.key || $0.url == station.url }
        save()
    }

    func filtered(by query: String) -> [Station] {
        stations.filter { $0.matches(query) }
    }

    private func saved(_ station: Station) -> Station? {
        stations.first { $0.key == station.key || $0.url == station.url }
    }

    private func load() {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
        do {
            let data = try Data(contentsOf: fileURL)
            stations = try JSONDecoder().decode([Station].self, from: data)
        } catch {
            stations = []
        }
    }

    private func save() {
        do {
            let data = try encoder.encode(stations)
            try data.write(to: fileURL, options: [.atomic])
        } catch {
            // Keep the in-memory list even if persistence fails.
        }
    }
}
