// Turning times and entity states into the words shown on screen. Plain functions, no framework.
import type { Entity } from "../../../shared/protocol";

/** How the household likes its times written. Set from the layout when it loads or changes. */
export const clockStyle = { hour24: false };

export function timeParts(now: Date) {
  const h24 = now.getHours();
  if (clockStyle.hour24) {
    const minute = String(now.getMinutes()).padStart(2, "0");
    return { hour: String(h24).padStart(2, "0"), minute, second: String(now.getSeconds()).padStart(2, "0"), ampm: "" };
  }
  const hour = h24 % 12 || 12;
  const minute = String(now.getMinutes()).padStart(2, "0");
  return { hour: String(hour), minute, second: String(now.getSeconds()).padStart(2, "0"), ampm: h24 < 12 ? "AM" : "PM" };
}

export function timeText(now: Date): string {
  const t = timeParts(now);
  return `${t.hour}:${t.minute}`;
}

export function dateText(now: Date): string {
  return now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" });
}

export function clockTime(iso: unknown): string {
  if (typeof iso !== "string") return "";
  const d = new Date(iso.replace(" ", "T"));
  return Number.isNaN(d.getTime()) ? "" : d.toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit", hour12: !clockStyle.hour24 });
}

export function num(value: unknown): number | undefined {
  const n = typeof value === "number" ? value : typeof value === "string" ? Number(value) : NaN;
  return Number.isFinite(n) ? n : undefined;
}

export function degrees(value: unknown): string {
  const n = num(value);
  return n === undefined ? "--" : `${Math.round(n)}°`;
}

const CONDITIONS: Record<string, string> = {
  "clear-night": "Clear",
  sunny: "Sunny",
  partlycloudy: "Partly cloudy",
  cloudy: "Cloudy",
  rainy: "Rain",
  pouring: "Heavy rain",
  snowy: "Snow",
  fog: "Fog",
  windy: "Windy",
  lightning: "Storms",
};

export function conditionText(weather: Entity | undefined): string {
  if (!weather) return "";
  return CONDITIONS[weather.state] ?? weather.state.replace(/[-_]/g, " ").replace(/^./, (c) => c.toUpperCase());
}

export function brightnessPercent(light: Entity): number | undefined {
  const b = num(light.attributes.brightness);
  return b === undefined ? undefined : Math.round((b / 255) * 100);
}

export function nextEventText(calendar: Entity | undefined): { title: string; time: string } | undefined {
  const title = calendar?.attributes.message;
  if (typeof title !== "string" || !title) return undefined;
  return { title, time: clockTime(calendar?.attributes.start_time) };
}
