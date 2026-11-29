// Live Home Assistant source. The long-lived token stays on the server.
import {
  callService,
  createConnection,
  createLongLivedTokenAuth,
  getConfig,
  subscribeEntities,
  type HassEntity,
} from "home-assistant-js-websocket";
import type { EnergyFlows, Entity } from "../shared/protocol";
import type { EntitySource } from "./source";

function toEntity(s: HassEntity): Entity {
  const friendly = s.attributes.friendly_name;
  return {
    id: s.entity_id,
    state: s.state,
    name: typeof friendly === "string" ? friendly : s.entity_id,
    attributes: s.attributes,
  };
}

export async function createHaSource(url: string, token: string): Promise<EntitySource> {
  // The library appends /api/websocket itself, so a trailing slash would make a bad address.
  const base = url.replace(/\/+$/, "");
  const connection = await createConnection({ auth: createLongLivedTokenAuth(base, token) });
  const entities = new Map<string, Entity>();
  const lastUpdated = new Map<string, string>();
  const listeners = new Set<(changed: Entity[]) => void>();

  // Home Assistant hands over the full entity map on every change; forward only what moved.
  subscribeEntities(connection, (all) => {
    const changed: Entity[] = [];
    for (const s of Object.values(all)) {
      if (lastUpdated.get(s.entity_id) === s.last_updated) continue;
      lastUpdated.set(s.entity_id, s.last_updated);
      const entity = toEntity(s);
      entities.set(entity.id, entity);
      changed.push(entity);
    }
    if (changed.length) for (const listener of listeners) listener(changed);
  });

  return {
    async siblings(entityId) {
      // Home Assistant groups entities by the device they belong to.
      const registry = await connection
        .sendMessagePromise<{ entity_id: string; device_id: string | null; disabled_by: string | null }[]>({ type: "config/entity_registry/list" })
        .catch(() => []);
      const device = registry.find((entry) => entry.entity_id === entityId)?.device_id;
      if (!device) return [];
      return registry
        .filter((entry) => entry.device_id === device && entry.entity_id !== entityId && !entry.disabled_by)
        .map((entry) => entities.get(entry.entity_id))
        .filter((entity): entity is Entity => !!entity);
    },
    async location() {
      const config = await getConfig(connection).catch(() => null);
      return config ? { name: config.location_name || "Home", latitude: config.latitude, longitude: config.longitude } : null;
    },
    mode: "live",
    get: (id) => entities.get(id),
    async energy() {
      // Which meters count as solar, grid and battery is whatever the Energy dashboard is set up with.
      const prefs = await connection.sendMessagePromise<{ energy_sources: any[] }>({ type: "energy/get_prefs" });
      const ids: Record<keyof EnergyFlows, string[]> = { solar: [], gridIn: [], gridOut: [], batteryIn: [], batteryOut: [] };
      for (const source of prefs.energy_sources ?? []) {
        if (source.type === "solar" && source.stat_energy_from) ids.solar.push(source.stat_energy_from);
        if (source.type === "battery") {
          if (source.stat_energy_from) ids.batteryOut.push(source.stat_energy_from);
          if (source.stat_energy_to) ids.batteryIn.push(source.stat_energy_to);
        }
        if (source.type === "grid") {
          for (const flow of source.flow_from ?? []) if (flow.stat_energy_from) ids.gridIn.push(flow.stat_energy_from);
          for (const flow of source.flow_to ?? []) if (flow.stat_energy_to) ids.gridOut.push(flow.stat_energy_to);
          // newer configurations name the two directions on the source itself
          if (source.stat_energy_from) ids.gridIn.push(source.stat_energy_from);
          if (source.stat_energy_to) ids.gridOut.push(source.stat_energy_to);
        }
      }
      const midnight = new Date();
      midnight.setHours(0, 0, 0, 0);
      const all = Object.values(ids).flat();
      const stats = all.length
        ? await connection.sendMessagePromise<Record<string, { start: number; change?: number | null }[]>>({
            type: "recorder/statistics_during_period",
            start_time: midnight.toISOString(),
            statistic_ids: all,
            period: "hour",
            types: ["change"],
          })
        : {};
      const byHour = new Map<number, { t: number } & EnergyFlows>();
      for (const key of Object.keys(ids) as (keyof EnergyFlows)[])
        for (const id of ids[key])
          for (const row of stats[id] ?? []) {
            const hour = byHour.get(row.start) ?? { t: row.start, solar: 0, gridIn: 0, gridOut: 0, batteryIn: 0, batteryOut: 0 };
            hour[key] += Math.max(0, row.change ?? 0);
            byHour.set(row.start, hour);
          }
      const hours = [...byHour.values()].sort((a, b) => a.t - b.t);
      const sum = (key: keyof EnergyFlows) => hours.reduce((total, hour) => total + hour[key], 0);
      const totals = { solar: sum("solar"), gridIn: sum("gridIn"), gridOut: sum("gridOut"), batteryIn: sum("batteryIn"), batteryOut: sum("batteryOut") };
      return { ...totals, home: totals.solar + totals.gridIn + totals.batteryOut - totals.gridOut - totals.batteryIn, hours };
    },
    camera(entityId, live) {
      const path = live ? "camera_proxy_stream" : "camera_proxy";
      return fetch(`${base}/api/${path}/${encodeURIComponent(entityId)}`, { headers: { Authorization: `Bearer ${token}` } });
    },
    async listItems(entityId) {
      const result = await connection.sendMessagePromise<{ items: any[] }>({ type: "todo/item/list", entity_id: entityId });
      return result.items.map((item) => ({ id: String(item.uid), title: String(item.summary), done: item.status === "completed" }));
    },
    async events(entityId, days) {
      const start = new Date();
      const end = new Date(Date.now() + days * 864e5);
      const response = await fetch(
        `${base}/api/calendars/${encodeURIComponent(entityId)}?start=${encodeURIComponent(start.toISOString())}&end=${encodeURIComponent(end.toISOString())}`,
        { headers: { Authorization: `Bearer ${token}` } },
      );
      if (!response.ok) throw new Error(`Home Assistant answered ${response.status}`);
      const rows = (await response.json()) as any[];
      return rows
        .map((row) => ({ title: String(row.summary), start: String(row.start?.dateTime ?? row.start?.date), allDay: !row.start?.dateTime }))
        .sort((a, b) => a.start.localeCompare(b.start));
    },
    list: () => [...entities.values()],
    async history(entityId, sinceMs) {
      const result = await connection.sendMessagePromise<Record<string, any[]>>({
        type: "history/history_during_period",
        start_time: new Date(sinceMs).toISOString(),
        entity_ids: [entityId],
        minimal_response: true,
        no_attributes: true,
      });
      // Home Assistant answers in a compact form (s, lu in seconds) or a long one (state, last_changed).
      const points = (result[entityId] ?? [])
        .map((row) => ({
          t: typeof row.lu === "number" ? row.lu * 1000 : Date.parse(row.last_changed ?? row.last_updated),
          v: Number(row.s ?? row.state),
        }))
        .filter((p) => Number.isFinite(p.t) && Number.isFinite(p.v));
      // A day of a busy sensor is thousands of readings; a chart needs a couple of hundred.
      const keepEvery = Math.max(1, Math.ceil(points.length / 240));
      return points.filter((_, i) => i % keepEvery === 0 || i === points.length - 1);
    },
    onChange(listener) {
      listeners.add(listener);
      return () => listeners.delete(listener);
    },
    async call(domain, service, entityId, data) {
      await callService(connection, domain, service, data, { entity_id: entityId });
    },
  };
}
