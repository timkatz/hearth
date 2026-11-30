import Foundation

/// The Hearth server's HTTP side: the layout and the few things that are fetched rather
/// than pushed (energy totals, a list's entries, a calendar's events, a camera's picture).
struct HearthAPI: Sendable {
    let base: URL
    /// Set when this is the built-in demo: answers come from the bundled home, not a server.
    let demo: DemoHome?

    /// Accepts what a person would type: "hearth.local:8787" as well as a full address.
    init?(address: String) {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }
        if !text.contains("://") { text = "http://" + text }
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), url.host != nil else { return nil }
        base = url
        demo = nil
    }

    /// The built-in demo home.
    init(demo: DemoHome) {
        base = URL(string: "http://demo.hearth")!
        self.demo = demo
    }

    func url(_ path: String, _ query: [String: String] = [:]) -> URL {
        var parts = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        if !query.isEmpty {
            parts.queryItems = query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        }
        return parts.url!
    }

    /// Where live entity updates come from: the same host, by WebSocket.
    var socketURL: URL {
        var parts = URLComponents(url: base.appendingPathComponent("ws"), resolvingAgainstBaseURL: false)!
        parts.scheme = base.scheme == "https" ? "wss" : "ws"
        return parts.url!
    }

    private func get<T: Decodable>(_ type: T.Type, _ path: String, _ query: [String: String] = [:]) async throws -> T {
        if let demo {
            guard let data = demo.answer(path, query) else { throw URLError(.fileDoesNotExist) }
            return try JSONDecoder().decode(T.self, from: data)
        }
        var request = URLRequest(url: url(path, query))
        request.timeoutInterval = 15
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }

    /// True when a Hearth server answers at this address.
    func reachable() async -> Bool {
        struct Health: Decodable { let ok: Bool }
        return ((try? await get(Health.self, "healthz"))?.ok) ?? false
    }

    func layout() async throws -> BoardLayout { try await get(BoardLayout.self, "api/layout") }

    /// The layout as the server holds it, every field, beside what this app reads from it.
    func wholeLayout() async throws -> (board: BoardLayout, whole: [String: Any]) {
        let data: Data
        if let demo {
            data = try JSONSerialization.data(withJSONObject: demo.layout)
        } else {
            var request = URLRequest(url: url("api/layout"))
            request.timeoutInterval = 15
            let (body, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            data = body
        }
        guard let whole = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw URLError(.cannotParseResponse) }
        return (try JSONDecoder().decode(BoardLayout.self, from: data), whole)
    }
    func energy() async throws -> EnergyDay { try await get(EnergyDay.self, "api/energy") }
    func list(_ entity: String) async throws -> [ListItem] { try await get([ListItem].self, "api/list", ["entity": entity]) }
    func events(_ entity: String) async throws -> [CalendarEvent] {
        try await get([CalendarEvent].self, "api/events", ["entity": entity, "days": "90"])
    }
    /// Hearth's own weather, when a place has been chosen for it in Settings.
    func weather() async throws -> Entity? { try await get(Entity?.self, "api/weather") }
    func weatherPlaces(named name: String) async throws -> [WeatherPlace] { try await get([WeatherPlace].self, "api/weather/search", ["q": name]) }
    /// Where Home Assistant says the home is, to about a kilometre.
    func weatherHome() async throws -> WeatherPlace? { try await get(WeatherPlace?.self, "api/weather/home") }

    func artCollections() async throws -> [ArtCollection] { try await get([ArtCollection].self, "api/art") }
    func artworks(_ collection: String) async throws -> [Artwork] { try await get([Artwork].self, "api/art", ["collection": collection]) }
    func entities() async throws -> [NamedEntity] { try await get([NamedEntity].self, "api/entities") }

    /// Change the saved layout. It is read and written whole, as the server holds it, so
    /// anything this app doesn't know about is kept exactly as it was.
    func changeLayout(_ change: (inout [String: Any]) -> Void) async throws {
        if let demo {
            var layout = demo.layout
            change(&layout)
            demo.layout = layout
            return
        }
        let (data, _) = try await URLSession.shared.data(from: url("api/layout"))
        guard var layout = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw URLError(.cannotParseResponse) }
        change(&layout)
        var request = URLRequest(url: url("api/layout"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: layout)
        let (_, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    }

    /// Every camera the home has, whether or not it is on the home face.
    func cameras() async throws -> [NamedEntity] {
        try await get([NamedEntity].self, "api/entities").filter { $0.id.hasPrefix("camera.") && $0.state != "unavailable" }
    }

    func cameraStill(_ entity: String, tick: Int) -> URL { url("api/camera", ["entity": entity, "t": String(tick)]) }
}
