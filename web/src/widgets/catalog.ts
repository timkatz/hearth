// What kinds of widget exist: their name, icon, the kind of entity they show, and starting size.
import type { Widget } from "../../../shared/layout";
import type { IconName } from "../lib/Icon.svelte";

export interface WidgetKind {
  type: Widget["type"];
  name: string;
  icon: IconName;
  /** The Home Assistant domain its entity comes from; absent when it shows no entity. */
  domain?: string;
  size: { w: number; h: number };
}

export const KINDS: WidgetKind[] = [
  { type: "clock", name: "Clock", icon: "clock", size: { w: 1, h: 1 } },
  { type: "light", name: "Light", icon: "bulb", domain: "light", size: { w: 1, h: 1 } },
  { type: "climate", name: "Thermostat", icon: "thermo", domain: "climate", size: { w: 2, h: 2 } },
  { type: "lock", name: "Lock", icon: "lock", domain: "lock", size: { w: 1, h: 1 } },
  { type: "cover", name: "Garage or cover", icon: "garage", domain: "cover", size: { w: 1, h: 1 } },
  { type: "fan", name: "Fan or purifier", icon: "fan", domain: "fan", size: { w: 1, h: 1 } },
  { type: "vacuum", name: "Robot vacuum", icon: "vacuum", domain: "vacuum", size: { w: 1, h: 1 } },
  { type: "energy", name: "Solar or power", icon: "bolt", domain: "sensor", size: { w: 2, h: 2 } },
  { type: "scene", name: "Scene", icon: "sparkle", domain: "scene", size: { w: 1, h: 1 } },
  { type: "media", name: "Music", icon: "play", domain: "media_player", size: { w: 2, h: 1 } },
  { type: "calendar", name: "Upcoming events", icon: "calendar", domain: "calendar", size: { w: 2, h: 1 } },
  { type: "list", name: "Shared list", icon: "list", domain: "todo", size: { w: 1, h: 2 } },
  { type: "camera", name: "Camera", icon: "camera", domain: "camera", size: { w: 2, h: 1 } },
  { type: "remote", name: "TV remote", icon: "remote", domain: "remote", size: { w: 1, h: 1 } },
  { type: "weather", name: "Weather", icon: "sun", domain: "weather", size: { w: 2, h: 1 } },
];

export function kindOf(type: Widget["type"]): WidgetKind | undefined {
  return KINDS.find((k) => k.type === type);
}

export const SIZES = [
  { name: "Small", w: 1, h: 1 },
  { name: "Wide", w: 2, h: 1 },
  { name: "Tall", w: 1, h: 2 },
  { name: "Large", w: 2, h: 2 },
];

export const ENERGY_STYLES = [
  { id: "flow", name: "Flow" },
  { id: "totals", name: "Totals" },
  { id: "bars", name: "By hour" },
  { id: "curve", name: "Power" },
];

/** The looks a kind of widget can take; the first is its default. */
export function stylesOf(type: Widget["type"]): { id: string; name: string }[] {
  return type === "clock" ? CLOCK_STYLES : type === "energy" ? ENERGY_STYLES : type === "climate" ? CLIMATE_STYLES : [];
}

export const CLIMATE_STYLES = [
  { id: "reading", name: "Reading" },
  { id: "dial", name: "Dial" },
  { id: "both", name: "Set and inside" },
];

export const CLOCK_STYLES = [
  { id: "analog", name: "Analog" },
  { id: "numerals", name: "Numerals" },
  { id: "digital", name: "Digital" },
  { id: "date", name: "Date" },
  { id: "words", name: "Words" },
];
