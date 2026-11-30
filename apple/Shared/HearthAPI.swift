import Foundation

/// The Hearth server's HTTP side: the layout and the few things that are fetched rather
/// than pushed (energy totals, a list's entries, a calendar's events, a camera's picture).
struct HearthAPI: Sendable {
    let base: URL

    /// Accepts what a person would type: "hearth.local:8787" as well as a full address.
    init?(address: String) {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty { return nil }
        if !text.contains("://") { text = "http://" + text }
        while text.hasSuffix("/") { text.removeLast() }
        guard let url = URL(string: text), url.host != nil else { return nil }
        base = url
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
    func energy() async throws -> EnergyDay { try await get(EnergyDay.self, "api/energy") }
    func list(_ entity: String) async throws -> [ListItem] { try await get([ListItem].self, "api/list", ["entity": entity]) }
    func events(_ entity: String) async throws -> [CalendarEvent] {
        try await get([CalendarEvent].self, "api/events", ["entity": entity, "days": "90"])
    }
    /// Hearth's own weather, when a place has been chosen for it in Settings.
    func weather() async throws -> Entity? { try await get(Entity?.self, "api/weather") }

    /// Every camera the home has, whether or not it is on the home face.
    func cameras() async throws -> [NamedEntity] {
        try await get([NamedEntity].self, "api/entities").filter { $0.id.hasPrefix("camera.") && $0.state != "unavailable" }
    }

    func cameraStill(_ entity: String, tick: Int) -> URL { url("api/camera", ["entity": entity, "t": String(tick)]) }
}
