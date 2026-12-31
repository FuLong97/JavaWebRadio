import Foundation
import Darwin

enum RadioBrowserError: LocalizedError {
    case unavailable
    case invalidResponse

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return "Station search is unavailable. Check your connection and retry."
        case .invalidResponse:
            return "The station list could not be read."
        }
    }
}

actor RadioBrowserAPI {
    static let shared = RadioBrowserAPI()

    private let userAgent = "JavaWebRadio-iOS/1.0"
    private let session: URLSession
    private var servers: [URL]?

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 7
        configuration.timeoutIntervalForResource = 25
        configuration.httpAdditionalHeaders = [
            "User-Agent": "JavaWebRadio-iOS/1.0",
            "Accept": "application/json"
        ]
        session = URLSession(configuration: configuration)
    }

    func search(_ query: StationQuery) async throws -> [Station] {
        var components = URLComponents()
        components.path = "/json/stations/search"
        var items: [URLQueryItem] = [
            URLQueryItem(name: "limit", value: "50"),
            URLQueryItem(name: "hidebroken", value: "true"),
            URLQueryItem(name: "order", value: "clickcount"),
            URLQueryItem(name: "reverse", value: "true")
        ]
        let name = query.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let country = query.country.trimmingCharacters(in: .whitespacesAndNewlines)
        let genre = query.genre.trimmingCharacters(in: .whitespacesAndNewlines)
        if !name.isEmpty { items.append(URLQueryItem(name: "name", value: name)) }
        if !country.isEmpty { items.append(URLQueryItem(name: "country", value: country)) }
        if !genre.isEmpty { items.append(URLQueryItem(name: "tag", value: genre)) }
        components.queryItems = items
        guard let query = components.percentEncodedQuery else { throw RadioBrowserError.invalidResponse }
        let path = "/json/stations/search?\(query)"

        let data = try await get(path: path)
        return try parseStations(data)
    }

    func registerClick(stationuuid: String) async {
        let uuid = stationuuid.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !uuid.isEmpty else { return }
        _ = try? await get(path: "/json/url/\(uuid)")
    }

    private func get(path: String) async throws -> Data {
        let deadline = Date().addingTimeInterval(25)
        var lastError: Error?
        for server in try await resolvedServers() {
            if Date() >= deadline { break }
            let base = server.absoluteString.hasSuffix("/") ? String(server.absoluteString.dropLast()) : server.absoluteString
            guard let url = URL(string: base + path) else {
                continue
            }
            var request = URLRequest(url: url)
            request.httpMethod = "GET"
            request.timeoutInterval = min(7, max(1, deadline.timeIntervalSinceNow))
            request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                    throw RadioBrowserError.unavailable
                }
                return data
            } catch {
                lastError = error
            }
        }
        servers = nil
        throw lastError ?? RadioBrowserError.unavailable
    }

    private func resolvedServers() async throws -> [URL] {
        if let servers, !servers.isEmpty { return servers }
        var discovered = await discoverServers()
        if discovered.isEmpty {
            discovered = await fetchServerList()
        }
        let fallbacks = [
            "https://de2.api.radio-browser.info",
            "https://nl1.api.radio-browser.info",
            "https://fi1.api.radio-browser.info"
        ].compactMap(URL.init(string:))
        for url in fallbacks where !discovered.contains(url) {
            discovered.append(url)
        }
        discovered.shuffle()
        servers = discovered
        return discovered
    }

    private func discoverServers() async -> [URL] {
        await Task.detached(priority: .utility) {
            RadioBrowserDNS.hosts().compactMap { URL(string: "https://\($0)") }
        }.value
    }

    private func fetchServerList() async -> [URL] {
        guard let url = URL(string: "https://all.api.radio-browser.info/json/servers") else { return [] }
        var request = URLRequest(url: url)
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 7
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return [] }
            let rows = try JSONDecoder().decode([ServerRow].self, from: data)
            return rows.compactMap { row in
                let name = row.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return nil }
                return URL(string: "https://\(name)")
            }
        } catch {
            return []
        }
    }

    private func parseStations(_ data: Data) throws -> [Station] {
        let rows: [APIStation]
        do {
            rows = try JSONDecoder().decode([APIStation].self, from: data)
        } catch {
            throw RadioBrowserError.invalidResponse
        }
        var result: [Station] = []
        var seen = Set<String>()
        for row in rows {
            var stream = (row.url_resolved ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if stream.isEmpty {
                stream = (row.url ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            }
            guard let parsed = URL(string: stream),
                  let scheme = parsed.scheme?.lowercased(),
                  scheme == "http" || scheme == "https",
                  parsed.host != nil else {
                continue
            }
            let station = Station(
                stationuuid: row.stationuuid ?? "",
                name: row.name ?? "",
                url: stream,
                country: row.country ?? "",
                tags: row.tags ?? "",
                codec: row.codec ?? ""
            )
            if seen.insert(station.key).inserted {
                result.append(station)
            }
        }
        return result
    }
}

private struct APIStation: Decodable {
    let stationuuid: String?
    let name: String?
    let url: String?
    let url_resolved: String?
    let country: String?
    let tags: String?
    let codec: String?
}

private struct ServerRow: Decodable {
    let name: String
}

enum RadioBrowserDNS {
    static func hosts() -> [String] {
        var hints = addrinfo()
        hints.ai_family = AF_UNSPEC
        hints.ai_socktype = SOCK_STREAM
        hints.ai_protocol = IPPROTO_TCP

        var info: UnsafeMutablePointer<addrinfo>?
        let status = getaddrinfo("all.api.radio-browser.info", "443", &hints, &info)
        guard status == 0, let first = info else { return [] }
        defer { freeaddrinfo(first) }

        var names: [String] = []
        var seen = Set<String>()
        var pointer: UnsafeMutablePointer<addrinfo>? = first
        while let current = pointer {
            var hostBuffer = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let lookup = getnameinfo(
                current.pointee.ai_addr,
                current.pointee.ai_addrlen,
                &hostBuffer,
                socklen_t(hostBuffer.count),
                nil,
                0,
                NI_NAMEREQD
            )
            if lookup == 0 {
                let host = String(cString: hostBuffer)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "."))
                    .lowercased()
                if host.contains("api.radio-browser.info"), seen.insert(host).inserted {
                    names.append(host)
                }
            }
            pointer = current.pointee.ai_next
        }
        return names
    }
}
