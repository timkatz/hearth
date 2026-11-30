import Foundation

// The same shapes the server and web app use (shared/protocol.ts and shared/layout.ts).

struct Entity: Codable, Equatable, Identifiable, Sendable {
    let id: String
    var state: String
    var name: String
    var attributes: [String: JSONValue]

    /// Home Assistant can currently reach the device behind this entity.
    var isLive: Bool { state != "unavailable" && state != "unknown" }
    var domain: String { String(id.prefix { $0 != "." }) }
}

struct Widget: Decodable, Identifiable, Equatable, Sendable {
    let id: String
    let type: String
    let w: Int
    let h: Int
    let entity: String?
    let name: String?
    let style: String?

    enum CodingKeys: String, CodingKey { case id, type, w, h, entity, name, style }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        type = try c.decode(String.self, forKey: .type)
        w = try c.decodeIfPresent(Int.self, forKey: .w) ?? 1
        h = try c.decodeIfPresent(Int.self, forKey: .h) ?? 1
        entity = try c.decodeIfPresent(String.self, forKey: .entity)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        style = try c.decodeIfPresent(String.self, forKey: .style)
    }
}

struct Face: Decodable, Equatable, Sendable {
    let id: String
    let tint: String
    let pattern: String
    let glass: String
    let columns: Int
    let rows: Int
    let widgets: [Widget]

    enum CodingKeys: String, CodingKey { case id, tint, pattern, glass, columns, rows, widgets }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        tint = try c.decodeIfPresent(String.self, forKey: .tint) ?? "periwinkle"
        pattern = try c.decodeIfPresent(String.self, forKey: .pattern) ?? "folds"
        glass = try c.decodeIfPresent(String.self, forKey: .glass) ?? "standard"
        columns = try c.decodeIfPresent(Int.self, forKey: .columns) ?? 6
        rows = try c.decodeIfPresent(Int.self, forKey: .rows) ?? 4
        widgets = try c.decode([Widget].self, forKey: .widgets)
    }
}

/// Entities the clock and standby read, wherever they appear.
struct BoardContext: Decodable, Equatable, Sendable {
    let weather: String?
    let climate: String?
    let calendar: String?
    let media: String?
    let solarPower: String?
    let sun: String?
}

/// One standby face's own choices.
struct FaceChoices: Decodable, Equatable, Sendable {
    let art: String?
    let options: [String: String]?
}

struct StandbySettings: Decodable, Equatable, Sendable {
    let active: String
    let idleSeconds: Int
    let art: String?
    let faces: [String: FaceChoices]
    let playlists: [Playlist]

    enum CodingKeys: String, CodingKey { case active, idleSeconds, art, faces, playlists }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        active = try c.decodeIfPresent(String.self, forKey: .active) ?? "digital"
        idleSeconds = try c.decodeIfPresent(Int.self, forKey: .idleSeconds) ?? 0
        art = try c.decodeIfPresent(String.self, forKey: .art)
        faces = try c.decodeIfPresent([String: FaceChoices].self, forKey: .faces) ?? [:]
        playlists = try c.decodeIfPresent([Playlist].self, forKey: .playlists) ?? []
    }

    /// The collection the Art face hangs: its own choice, else the one for all faces.
    var artCollection: String { faces["art"]?.art ?? art ?? "vangogh" }
}

/// A painting from the museum's public-domain collection.
struct Artwork: Decodable, Equatable, Sendable {
    let title: String
    let artist: String
    let date: String
    let image: String
    /// Width over height, when the museum records it.
    var ratio: Double?
    var link: String?
}

/// Paintings chosen by hand, kept with the layout so every screen has them.
struct Playlist: Decodable, Equatable, Sendable, Identifiable {
    let id: String
    let name: String
    let works: [Artwork]
}

struct ArtCollection: Decodable, Identifiable, Sendable {
    let id: String
    let name: String
}

struct BoardLayout: Decodable, Equatable, Sendable {
    let faces: [Face]
    let context: BoardContext
    let standby: StandbySettings
    let clock24: Bool?
    /// Where Hearth's own weather is for, when a place has been chosen.
    let weather: WeatherPlace?

    /// Every entity this screen shows, to ask the server for updates on.
    var entityIDs: [String] {
        var ids = Set(faces.flatMap { $0.widgets.compactMap(\.entity) })
        for id in [context.weather, context.climate, context.calendar, context.media, context.solarPower, context.sun] {
            if let id { ids.insert(id) }
        }
        return ids.sorted()
    }
}

/// An entity as the picker lists it: just enough to name it.
struct NamedEntity: Decodable, Identifiable, Sendable {
    let id: String
    let name: String
    let state: String
}

struct EnergyDay: Decodable, Sendable {
    let solar: Double
    let gridIn: Double
    let gridOut: Double
    let batteryIn: Double
    let batteryOut: Double
    let home: Double
}

struct ListItem: Decodable, Identifiable, Sendable {
    let id: String
    let title: String
    let done: Bool
}

struct CalendarEvent: Decodable, Sendable {
    let title: String
    let start: String
    let allDay: Bool
}

/// A place weather can be had for: one found by name, or the one in use.
struct WeatherPlace: Decodable, Equatable, Sendable, Hashable {
    let name: String
    let latitude: Double
    let longitude: Double
    var unit: String?
}

/// Who uses Hearth, and the places its screens are in.
struct People: Decodable, Equatable, Sendable {
    struct Person: Decodable, Equatable, Sendable, Identifiable {
        let id: String
        let name: String
        let locked: Bool
        /// Places where this person keeps a separate layout.
        let own: [String]
        /// A character for their picture, and when their photograph was set, if either.
        var avatar: String?
        var photo: Double?
    }
    struct Place: Decodable, Equatable, Sendable, Identifiable {
        let id: String
        let name: String
    }
    let people: [Person]
    let places: [Place]
}
