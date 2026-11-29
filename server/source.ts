import type { CalendarEvent, EnergyDay, Entity, HistoryPoint, ListItem } from "../shared/protocol";

// Where entity state comes from: Home Assistant, or the built-in mock home.
export interface EntitySource {
  mode: "mock" | "live";
  get(id: string): Entity | undefined;
  /** Every entity the home has, for choosing what a widget shows. */
  list(): Entity[];
  /** A numeric entity's readings since a moment in time, oldest first. */
  history(entityId: string, sinceMs: number): Promise<HistoryPoint[]>;
  /** The entries of a to-do list entity. */
  listItems(entityId: string): Promise<ListItem[]>;
  /** A calendar entity's events over the coming days, soonest first. */
  events(entityId: string, days: number): Promise<CalendarEvent[]>;
  /** Today's energy, from the sources set up in Home Assistant's Energy dashboard. */
  energy(): Promise<EnergyDay>;
  /** A camera's current picture, or its live stream, passed straight through. */
  camera(entityId: string, live: boolean): Promise<Response>;
  /** The other entities on the same device: a camera's floodlight, its motion switch, its battery. */
  siblings(entityId: string): Promise<Entity[]>;
  /** Where the home is, as set up in Home Assistant, for "use my home's location". */
  location(): Promise<{ name: string; latitude: number; longitude: number } | null>;
  onChange(listener: (changed: Entity[]) => void): () => void;
  call(domain: string, service: string, entityId: string, data?: Record<string, unknown>): Promise<void>;
}
