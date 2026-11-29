// The wire protocol between the server and every client (web today, Swift later).
// Clients never speak Home Assistant's API; they speak only this.
import { z } from "zod";

export const Entity = z.object({
  id: z.string(),
  state: z.string(),
  name: z.string(),
  attributes: z.record(z.string(), z.unknown()),
});
export type Entity = z.infer<typeof Entity>;

export const ClientMessage = z.discriminatedUnion("type", [
  // Replace the set of entities this client wants updates for.
  z.object({ type: z.literal("subscribe"), entities: z.array(z.string()) }),
  // Call a Home Assistant action on one entity. `id` is echoed in the result.
  z.object({
    type: z.literal("call"),
    id: z.string(),
    domain: z.string(),
    service: z.string(),
    entityId: z.string(),
    data: z.record(z.string(), z.unknown()).optional(),
  }),
]);
export type ClientMessage = z.infer<typeof ClientMessage>;

export type ServerMessage =
  | { type: "hello"; mode: "mock" | "live" }
  // Current state of entities: the full subscribed set after `subscribe`, then only what changed.
  | { type: "entities"; entities: Entity[] }
  | { type: "result"; id: string; ok: boolean; error?: string };

/** One reading of a numeric entity: when (ms since 1970) and its value. */
export interface HistoryPoint {
  t: number;
  v: number;
}

/** One entry on a shared list, such as a grocery item. */
export interface ListItem {
  id: string;
  title: string;
  done: boolean;
}

/** One calendar event. `start` is an ISO date, or date and time. */
export interface CalendarEvent {
  title: string;
  start: string;
  allDay: boolean;
}

/** Energy in and out over a span of time, in kWh. */
export interface EnergyFlows {
  solar: number;
  gridIn: number; // bought from the grid
  gridOut: number; // sold to the grid
  batteryIn: number; // charged
  batteryOut: number; // discharged
}

/** Today's energy: totals, what the home used, and the same broken down by hour. */
export interface EnergyDay extends EnergyFlows {
  home: number;
  hours: ({ t: number } & EnergyFlows)[];
}

export function domainOf(entityId: string): string {
  return entityId.slice(0, entityId.indexOf("."));
}
