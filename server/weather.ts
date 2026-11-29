// Hearth's own weather, for homes with no weather source in Home Assistant. Given a place,
// it reads current conditions and a few days ahead from Open-Meteo (no account or key), and
// presents them as one entity, weather.hearth, shaped like Home Assistant's own.
//
// The only thing sent out is the place's coordinates, rounded to about a kilometre.
import type { Entity } from "../shared/protocol";

export const WEATHER_ID = "weather.hearth";

export interface Place {
  name: string;
  latitude: number;
  longitude: number;
  unit: "F" | "C";
}

const REFRESH_MS = 10 * 60_000;
const round = (n: number) => Math.round(n * 100) / 100;

/** Open-Meteo's weather codes, as Home Assistant's condition names. */
function condition(code: number, day: boolean): string {
  if (code === 0) return day ? "sunny" : "clear-night";
  if (code <= 2) return "partlycloudy";
  if (code === 3) return "cloudy";
  if (code === 45 || code === 48) return "fog";
  if (code >= 95) return "lightning-rainy";
  if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snowy";
  if (code === 65 || code === 67 || code === 82) return "pouring";
  return "rainy";
}

/** Places matching a typed name: "Austin" gives Austin, Texas and its namesakes. */
export async function searchPlaces(query: string): Promise<Omit<Place, "unit">[]> {
  const url = `https://geocoding-api.open-meteo.com/v1/search?count=6&language=en&format=json&name=${encodeURIComponent(query)}`;
  const response = await fetch(url, { signal: AbortSignal.timeout(8000) });
  if (!response.ok) return [];
  const body = (await response.json()) as { results?: { name: string; admin1?: string; country?: string; latitude: number; longitude: number }[] };
  return (body.results ?? []).map((r) => ({
    name: [r.name, r.admin1, r.country].filter(Boolean).join(", "),
    latitude: round(r.latitude),
    longitude: round(r.longitude),
  }));
}

let cached: { key: string; at: number; entity: Entity } | null = null;

export async function weatherFor(place: Place): Promise<Entity | null> {
  const key = `${place.latitude},${place.longitude},${place.unit}`;
  if (cached && cached.key === key && Date.now() - cached.at < REFRESH_MS) return cached.entity;
  const params = new URLSearchParams({
    latitude: String(round(place.latitude)),
    longitude: String(round(place.longitude)),
    current: "temperature_2m,relative_humidity_2m,weather_code,wind_speed_10m,is_day,apparent_temperature",
    daily: "weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max",
    temperature_unit: place.unit === "F" ? "fahrenheit" : "celsius",
    wind_speed_unit: place.unit === "F" ? "mph" : "kmh",
    timezone: "auto",
    forecast_days: "6",
  });
  try {
    const response = await fetch(`https://api.open-meteo.com/v1/forecast?${params}`, { signal: AbortSignal.timeout(8000) });
    if (!response.ok) throw new Error(`weather service answered ${response.status}`);
    const body = (await response.json()) as any;
    const now = body.current;
    const days = body.daily;
    const entity: Entity = {
      id: WEATHER_ID,
      name: place.name.split(",")[0]!,
      state: condition(now.weather_code, now.is_day === 1),
      attributes: {
        temperature: now.temperature_2m,
        temperature_unit: `°${place.unit}`,
        apparent_temperature: now.apparent_temperature,
        humidity: now.relative_humidity_2m,
        wind_speed: now.wind_speed_10m,
        wind_speed_unit: place.unit === "F" ? "mph" : "km/h",
        high: days.temperature_2m_max[0],
        low: days.temperature_2m_min[0],
        forecast: (days.time as string[]).map((date, i) => ({
          date,
          condition: condition(days.weather_code[i], true),
          high: days.temperature_2m_max[i],
          low: days.temperature_2m_min[i],
          rain: days.precipitation_probability_max?.[i] ?? null,
        })),
      },
    };
    cached = { key, at: Date.now(), entity };
    return entity;
  } catch (error) {
    console.log(`weather: ${error instanceof Error ? error.message : error}`);
    return cached?.key === key ? cached.entity : null; // an old reading beats none
  }
}
