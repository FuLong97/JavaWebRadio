import Foundation

struct Station: Identifiable, Codable, Hashable {
    var id: String { key }

    let stationuuid: String
    let name: String
    let url: String
    let country: String
    let tags: String
    let codec: String

    init(stationuuid: String, name: String, url: String, country: String, tags: String, codec: String) {
        self.stationuuid = stationuuid.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        self.name = cleanedName.isEmpty ? "Unnamed station" : cleanedName
        self.url = url.trimmingCharacters(in: .whitespacesAndNewlines)
        self.country = country.trimmingCharacters(in: .whitespacesAndNewlines)
        self.tags = tags.trimmingCharacters(in: .whitespacesAndNewlines)
        self.codec = codec.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var key: String { stationuuid.isEmpty ? url : stationuuid }

    var details: String {
        [country, tags, codec.uppercased()]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    func matches(_ query: String) -> Bool {
        let needle = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if needle.isEmpty { return true }
        return (name + " " + country + " " + tags + " " + codec).lowercased().contains(needle)
    }
}

struct StationQuery: Equatable {
    var name: String = ""
    var country: String = ""
    var genre: String = ""

    var isEmpty: Bool {
        name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && country.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && genre.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
