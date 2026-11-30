// A pretend home, so the dashboard runs with no Home Assistant configured.
import { domainOf, type Entity } from "../shared/protocol";
import { predict } from "../shared/predict";
import type { EntitySource } from "./source";

function todayAt(hours: number, minutes: number, addDays = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + addDays);
  d.setHours(hours, minutes, 0, 0);
  return d.toISOString();
}

function seed(): Entity[] {
  const now = new Date();
  const sunrise = new Date(todayAt(6, 34));
  const sunset = new Date(todayAt(16, 46));
  const up = now >= sunrise && now < sunset;
  const e = (id: string, state: string, name: string, attributes: Record<string, unknown> = {}): Entity => ({
    id,
    state,
    name,
    attributes,
  });
  return [
    e("light.living_room", "on", "Living Room", { brightness: 153 }),
    e("light.kitchen", "on", "Kitchen", { brightness: 255 }),
    e("light.bedroom", "off", "Bedroom"),
    e("lock.front_door", "locked", "Front Door"),
    e("cover.garage_door", "closed", "Garage"),
    e("climate.downstairs", "heat", "Downstairs", {
      temperature: 70,
      current_temperature: 69,
      current_humidity: 41,
      hvac_action: "heating",
    }),
    e("scene.morning", "unknown", "Morning"),
    e("scene.movie", "unknown", "Movie"),
    e("scene.away", "unknown", "Away"),
    e("scene.goodnight", "unknown", "Goodnight"),
    e("media_player.kitchen", "paused", "Kitchen speaker", { media_title: "Morning Jazz" }),
    e("remote.living_room_tv", "on", "Living room TV"),
    e("media_player.living_room_tv", "idle", "Living room TV", { source_list: ["TV", "Netflix", "YouTube", "Music", "Photos", "Fitness"], source: "TV" }),
    e("camera.front_door", "idle", "Front Door"),
    e("calendar.family", "off", "Family", {
      message: "Dentist",
      start_time: todayAt(14, 30, now.getHours() >= 14 ? 1 : 0),
    }),
    e("weather.home", up ? "sunny" : "clear-night", "Home", { temperature: 54, temperature_unit: "°F" }),
    e("sun.sun", up ? "above_horizon" : "below_horizon", "Sun", {
      next_rising: todayAt(6, 34, now >= sunrise ? 1 : 0),
      next_setting: todayAt(16, 46, now >= sunset ? 1 : 0),
    }),
    e("sensor.solar_power", up ? "3.2" : "0", "Solar power", { unit_of_measurement: "kW" }),
    e("vacuum.robot", "docked", "Robot", { battery_level: 100 }),
    e("fan.purifier", "on", "Purifier", { percentage: 40, preset_modes: ["auto", "manual", "heat"], preset_mode: "manual", oscillating: false }),
    e("todo.groceries", "3", "Groceries"),
    e("person.alex", "home", "Alex"),
    e("person.sam", "home", "Sam"),
    e("person.jo", "home", "Jo"),
  ];
}

// What each mock scene does, as [entity, service, data] steps.
const SCENES: Record<string, [string, string, Record<string, unknown>?][]> = {
  "scene.morning": [
    ["light.kitchen", "turn_on", { brightness: 255 }],
    ["light.living_room", "turn_on", { brightness: 153 }],
  ],
  "scene.movie": [
    ["light.living_room", "turn_on", { brightness: 51 }],
    ["light.kitchen", "turn_off"],
  ],
  "scene.away": [
    ["light.living_room", "turn_off"],
    ["light.kitchen", "turn_off"],
    ["light.bedroom", "turn_off"],
    ["lock.front_door", "lock"],
    ["cover.garage_door", "close_cover"],
  ],
  "scene.goodnight": [
    ["light.living_room", "turn_off"],
    ["light.kitchen", "turn_off"],
    ["light.bedroom", "turn_off"],
    ["lock.front_door", "lock"],
  ],
};

export function createMockSource(latencyMs = 150): EntitySource {
  const entities = new Map(seed().map((e) => [e.id, e]));
  const groceries = [
    { id: "1", title: "Milk", done: false },
    { id: "2", title: "Eggs", done: false },
    { id: "3", title: "Tortillas", done: false },
    { id: "4", title: "Coffee beans", done: true },
  ];
  const listeners = new Set<(changed: Entity[]) => void>();

  function apply(entityId: string, service: string, data?: Record<string, unknown>): Entity {
    const entity = entities.get(entityId);
    if (!entity) throw new Error(`Unknown entity ${entityId}`);
    const domain = domainOf(entityId);
    const next = predict(entity, domain, service, data);
    if (!next) throw new Error(`The mock home does not support ${domain}.${service}`);
    entities.set(entityId, next);
    return next;
  }

  return {
    mode: "mock",
    // the television's player is on the same device as its remote
    siblings: async (entityId: string) => (entityId === "remote.living_room_tv" ? [entities.get("media_player.living_room_tv")!] : []),
    location: async () => ({ name: "San Francisco", latitude: 37.77, longitude: -122.42 }),
    get: (id) => entities.get(id),
    list: () => [...entities.values()],
    // A plausible clear day: nothing before sunrise, a smooth rise to early afternoon, and down again.
    async history(_entityId, sinceMs) {
      const rise = new Date(todayAt(6, 34)).getTime();
      const set = new Date(todayAt(16, 46)).getTime();
      const points = [];
      for (let t = Math.max(sinceMs, rise - 3600_000); t <= Date.now(); t += 600_000) {
        const part = (t - rise) / (set - rise);
        points.push({ t, v: part > 0 && part < 1 ? Math.round(Math.sin(Math.PI * part) ** 1.4 * 520) / 100 : 0 });
      }
      return points;
    },
    onChange(listener) {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    // A sunny day with a battery: solar covers the middle of the day, the grid the rest.
    async energy() {
      const start = new Date().setHours(0, 0, 0, 0);
      const now = new Date().getHours();
      const hours = Array.from({ length: now + 1 }, (_, h) => {
        const sun = h >= 7 && h <= 16 ? Math.sin((Math.PI * (h - 6.5)) / 10) ** 1.4 * 4.6 : 0;
        const use = 0.9 + (h >= 17 ? 0.9 : 0) + (h === 12 ? 0.6 : 0);
        const spare = Math.max(0, sun - use);
        const short = Math.max(0, use - sun);
        const round = (n: number) => Math.round(n * 100) / 100;
        return { t: start + h * 3600_000, solar: round(sun), gridIn: round(short * 0.7), gridOut: round(spare * 0.6), batteryIn: round(spare * 0.4), batteryOut: round(short * 0.3) };
      });
      const sum = (key: "solar" | "gridIn" | "gridOut" | "batteryIn" | "batteryOut") => Math.round(hours.reduce((total, h) => total + h[key], 0) * 10) / 10;
      const totals = { solar: sum("solar"), gridIn: sum("gridIn"), gridOut: sum("gridOut"), batteryIn: sum("batteryIn"), batteryOut: sum("batteryOut") };
      return { ...totals, home: Math.round((totals.solar + totals.gridIn + totals.batteryOut - totals.gridOut - totals.batteryIn) * 10) / 10, hours };
    },
    // A drawn doorstep stands in for a camera.
    async camera() {
      const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 640 360"><rect width="640" height="360" fill="#27323d"/><rect y="250" width="640" height="110" fill="#3d4a55"/><rect x="250" y="70" width="140" height="190" rx="6" fill="#52463a"/><circle cx="372" cy="170" r="6" fill="#d8c08a"/><rect x="60" y="110" width="110" height="90" fill="#8fb4c9" opacity=".5"/><rect x="470" y="110" width="110" height="90" fill="#8fb4c9" opacity=".5"/></svg>`;
      return new Response(svg, { headers: { "content-type": "image/svg+xml" } });
    },
    listItems: async () => groceries.map((item) => ({ ...item })),
    async events(_entityId, days) {
      const day = (offset: number) => {
        const d = new Date();
        d.setDate(d.getDate() + offset);
        return d.toISOString().slice(0, 10);
      };
      const christmas = `${new Date().getFullYear()}-12-25`;
      const until = new Date(Date.now() + days * 864e5).toISOString().slice(0, 10);
      return [
        { title: "Dentist", start: String(entities.get("calendar.family")?.attributes.start_time), allDay: false },
        { title: "Science camp", start: day(6), allDay: true },
        { title: "Dinner with Sam", start: day(9), allDay: true },
        { title: "Christmas", start: christmas, allDay: true },
      ].filter((event) => event.start.slice(0, 10) <= until);
    },
    async call(domain, service, entityId, data) {
      await new Promise((r) => setTimeout(r, latencyMs));
      if (domain === "todo" && service === "update_item") {
        const item = groceries.find((g) => g.id === data?.item);
        if (!item) throw new Error("No such list item");
        item.done = data?.status === "completed";
        const open = groceries.filter((g) => !g.done).length;
        const list = { ...entities.get(entityId)!, state: String(open) };
        entities.set(entityId, list);
        for (const listener of listeners) listener([list]);
        return;
      }
      const steps = domain === "scene" && service === "turn_on" ? SCENES[entityId] : undefined;
      if (domain === "scene" && !steps) throw new Error(`Unknown scene ${entityId}`);
      const changed = steps
        ? steps.map(([id, stepService, stepData]) => apply(id, stepService, stepData))
        : [apply(entityId, service, data)];
      for (const listener of listeners) listener(changed);
    },
  };
}
