import Foundation

/// Turning entity states and times into the words shown on screen.
enum Format {
    static func degrees(_ value: JSONValue?) -> String {
        guard let number = value?.double else { return "--" }
        return "\(Int(number.rounded()))°"
    }

    static func number(_ value: Double) -> String {
        value >= 10 ? String(Int(value.rounded())) : String(format: "%.1f", value)
    }

    /// "partlycloudy" and "clear-night" as a person would say them.
    static func condition(_ state: String) -> String {
        let known = [
            "clear-night": "Clear", "partlycloudy": "Partly cloudy", "lightning-rainy": "Thunderstorms",
            "snowy-rainy": "Sleet", "pouring": "Heavy rain", "rainy": "Rain", "snowy": "Snow",
        ]
        if let words = known[state] { return words }
        let spaced = state.replacingOccurrences(of: "-", with: " ").replacingOccurrences(of: "_", with: " ")
        return spaced.prefix(1).uppercased() + spaced.dropFirst()
    }

    /// The SF Symbol for a weather condition.
    static func weatherSymbol(_ state: String) -> String {
        if state.contains("lightning") { return "cloud.bolt.rain.fill" }
        if state.contains("snow") || state.contains("hail") { return "cloud.snow.fill" }
        if state.contains("rain") || state.contains("pour") { return "cloud.rain.fill" }
        if state.contains("fog") { return "cloud.fog.fill" }
        if state.contains("partly") { return "cloud.sun.fill" }
        if state.contains("cloud") || state.contains("wind") { return "cloud.fill" }
        if state.contains("night") { return "moon.stars.fill" }
        return "sun.max.fill"
    }

    static func time(_ date: Date, hour24: Bool) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = hour24 ? "HH:mm" : "h:mm"
        return formatter.string(from: date)
    }

    static func longDate(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).month(.wide).day())
    }

    /// "Today 2:30 PM", "Tomorrow", "Saturday" or "Dec 25".
    static func when(_ event: CalendarEvent) -> String {
        let text = event.allDay ? String(event.start.prefix(10)) + "T00:00:00" : event.start
        let parsers: [ISO8601DateFormatter] = {
            let withFraction = ISO8601DateFormatter()
            withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let plain = ISO8601DateFormatter()
            let local = ISO8601DateFormatter()
            local.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime, .withDashSeparatorInDate]
            local.timeZone = .current
            return [withFraction, plain, local]
        }()
        guard let start = parsers.lazy.compactMap({ $0.date(from: text) }).first else { return "" }
        let calendar = Calendar.current
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: .now), to: calendar.startOfDay(for: start)).day ?? 0
        let clock = event.allDay ? "" : " " + start.formatted(date: .omitted, time: .shortened)
        if days <= 0 { return "Today" + clock }
        if days == 1 { return "Tomorrow" + clock }
        if days < 7 { return start.formatted(.dateTime.weekday(.wide)) + clock }
        return start.formatted(.dateTime.month(.abbreviated).day())
    }
}
