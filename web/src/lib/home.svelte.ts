// The live state of the home as this screen sees it, and the way to change it.
// In Swift this is one @Observable class with the same properties and methods.
import { predict } from "../../../shared/predict";
import { domainOf, type Entity, type ServerMessage } from "../../../shared/protocol";
import { Connection } from "./connection";

// How long to wait for the server to answer a call, and then for the device to report the change.
const CONFIRM_TIMEOUT_MS = 4000;

export class Home {
  entities = $state<Record<string, Entity>>({});
  connected = $state(false);
  mode = $state<"mock" | "live" | null>(null);
  /** Entities whose last action was rejected or never confirmed; cleared after the shake. */
  failed = $state<Record<string, boolean>>({});

  /** Names of things that aren't Home Assistant entities: iCloud lists and calendars. */
  labels = $state<Record<string, string>>({});
  labelsLoaded = $state(false);

  private connection: Connection;
  private wanted: string[] = [];
  private confirmed: Record<string, Entity> = {};
  private pending = new Map<string, { entityId: string; timer: ReturnType<typeof setTimeout> }>();
  private nextCallId = 1;

  constructor() {
    this.connection = new Connection({
      onOpen: () => {
        this.connected = true;
        this.connection.send({ type: "subscribe", entities: this.wanted });
      },
      onClose: () => (this.connected = false),
      onMessage: (message) => this.receive(message),
    });
    void this.loadLabels();
    setInterval(() => void this.loadLabels(), 60_000);
    void this.loadWeather();
    setInterval(() => void this.loadWeather(), 5 * 60_000);
  }

  get(id: string | undefined): Entity | undefined {
    return id ? this.entities[id] : undefined;
  }

  /** The entity only if Home Assistant can currently reach the device behind it. */
  live(id: string | undefined): Entity | undefined {
    const entity = this.get(id);
    return entity && entity.state !== "unavailable" && entity.state !== "unknown" ? entity : undefined;
  }

  name(id: string | undefined): string {
    const known = this.get(id)?.name ?? (id ? this.labels[id] : undefined);
    if (known) return known;
    // Never show an iCloud list's internal id: without a sign-in its real name is unknown.
    if (id?.includes(".icloud_")) return id.startsWith("calendar.") ? "iCloud calendar" : "iCloud list";
    return id ?? "";
  }

  /** This comes from iCloud, and iCloud isn't signed in (or no longer has it). */
  needsIcloud(id: string | undefined): boolean {
    return !!id && id.includes(".icloud_") && this.labelsLoaded && !this.labels[id];
  }

  /** An iCloud list is called what it is called in Reminders, with no need to name the widget. */
  async loadLabels() {
    const choices: { id: string; name: string }[] = await fetch("/api/entities?icloud")
      .then((r) => r.json())
      .catch(() => []);
    this.labelsLoaded = true;
    for (const id of Object.keys(this.labels)) if (!choices.some((c) => c.id === id)) delete this.labels[id];
    for (const choice of choices) this.labels[choice.id] = choice.name.replace(/ \((iCloud|shared)\)/g, "");
  }

  /** Hearth's own weather (Settings, Weather) arrives beside the home's entities, as one more. */
  async loadWeather() {
    const weather: Entity | null = await fetch("/api/weather")
      .then((r) => r.json())
      .catch(() => undefined);
    if (weather === undefined) return; // couldn't ask; keep what we have
    if (weather) this.entities[weather.id] = this.confirmed[weather.id] = weather;
    else delete this.entities["weather.hearth"];
  }

  subscribe(ids: string[]) {
    this.wanted = ids;
    this.connection.send({ type: "subscribe", entities: ids });
  }

  /** Run an action. The screen updates at once and falls back if the home disagrees. */
  call(entityId: string, service: string, data?: Record<string, unknown>) {
    const domain = domainOf(entityId);
    const id = String(this.nextCallId++);
    if (!this.connection.send({ type: "call", id, domain, service, entityId, data })) {
      this.fail(entityId);
      return;
    }
    const current = this.entities[entityId];
    const guess = current && predict(current, domain, service, data);
    if (guess) this.entities[entityId] = guess;
    const timer = setTimeout(() => this.settle(id, false), CONFIRM_TIMEOUT_MS);
    this.pending.set(id, { entityId, timer });
  }

  private receive(message: ServerMessage) {
    if (message.type === "hello") this.mode = message.mode;
    else if (message.type === "entities")
      for (const entity of message.entities) {
        this.confirmed[entity.id] = entity;
        this.entities[entity.id] = entity;
      }
    else if (message.type === "result") this.settle(message.id, message.ok);
  }

  private settle(callId: string, ok: boolean) {
    const call = this.pending.get(callId);
    if (!call) return;
    clearTimeout(call.timer);
    this.pending.delete(callId);
    if (!ok) return this.fail(call.entityId);
    // Accepted is not the same as done: if the device never reports the new state,
    // stop showing our guess and go back to what the home actually says.
    setTimeout(() => {
      const real = this.confirmed[call.entityId];
      if (real && ![...this.pending.values()].some((p) => p.entityId === call.entityId)) this.entities[call.entityId] = real;
    }, CONFIRM_TIMEOUT_MS);
  }

  private fail(entityId: string) {
    const real = this.confirmed[entityId];
    if (real) this.entities[entityId] = real;
    this.failed[entityId] = true;
    setTimeout(() => delete this.failed[entityId], 600);
  }
}

export const home = new Home();
