import Foundation

/// The Hearth server's HTTP side: the layout and the few things that are fetched rather
/// than pushed (energy totals, a list's entries, a calendar's events, a camera's picture).
struct HearthAPI: Sendable {
    let base: URL
    /// Set when this is the built-in demo: answers come from the bundled home, not a server.
    let demo: DemoHome?
    /// Whose layout this screen shows, and where the screen is. Sent with every request.
    var who = Who()

    struct Who: Sendable, Equatable {
        var person: String?
        var place: String?
        var key: String?
    }

    /// A request to the server, saying whose layout is meant.
    func request(_ url: URL) -> URLRequest {
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        if let person = who.person { request.setValue(person, forHTTPHeaderField: "x-hearth-profile") }
        if let place = who.place { request.setValue(place, forHTTPHeaderField: "x-hearth-place") }
        if let key = who.key, !key.isEmpty { request.setValue(key, forHTTPHeaderField: "x-hearth-key") }
        return request
    }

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
        let (data, response) = try await URLSession.shared.data(for: request(url(path, query)))
        if (response as? HTTPURLResponse)?.statusCode == 401 { throw URLError(.userAuthenticationRequired) }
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
            let (body, response) = try await URLSession.shared.data(for: request(url("api/layout")))
            if (response as? HTTPURLResponse)?.statusCode == 401 { throw URLError(.userAuthenticationRequired) }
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
        let (data, _) = try await URLSession.shared.data(for: request(url("api/layout")))
        guard var layout = try JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw URLError(.cannotParseResponse) }
        change(&layout)
        var request = request(url("api/layout"))
        request.httpMethod = "PUT"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try JSONSerialization.data(withJSONObject: layout)
        let (_, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
    }

    /// Hearth's own characters for a person's picture: an id and a name each.
    func originals() async throws -> [ArtCollection] { try await get([ArtCollection].self, "api/profiles/art") }

    /// Who uses Hearth and where its screens are. Empty in the demo.
    func people() async throws -> People {
        if demo != nil { return People(people: [], places: []) }
        return try await get(People.self, "api/profiles")
    }

    /// Try a PIN; the key it gives opens that person's layout from this screen.
    func unlock(_ person: String, pin: String) async -> String? {
        struct Answer: Decodable { let key: String }
        var request = request(url("api/profiles/unlock"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["person": person, "pin": pin])
        guard let (data, response) = try? await URLSession.shared.data(for: request), (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return (try? JSONDecoder().decode(Answer.self, from: data))?.key
    }

    /// Change who and where. Returns the answer's "key" when a PIN was set, and an error to show.
    func editPeople(_ action: [String: Any]) async -> (key: String?, error: String?) {
        var request = request(url("api/profiles"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "content-type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: action)
        guard let (data, _) = try? await URLSession.shared.data(for: request), let answer = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return (nil, "The server didn't answer.") }
        if answer["ok"] as? Bool == true { return (answer["key"] as? String, nil) }
        let error = answer["error"] as? String
        return (nil, error == "locked" ? "That profile is locked. Unlock it first." : (error ?? "That didn't work."))
    }

    /// Every camera the home has, whether or not it is on the home face.
    func cameras() async throws -> [NamedEntity] {
        try await get([NamedEntity].self, "api/entities").filter { $0.id.hasPrefix("camera.") && $0.state != "unavailable" }
    }

    func cameraStill(_ entity: String, tick: Int) -> URL { url("api/camera", ["entity": entity, "t": String(tick)]) }
}
