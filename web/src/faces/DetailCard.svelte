<script lang="ts">
  // The card that opens when a tile is held: everything the tile can't fit. Full controls,
  // and what the device is reporting.
  import type { CalendarEvent, Entity, HistoryPoint, ListItem } from "../../../shared/protocol";
  import { updateWidget, widgetById } from "../lib/board.svelte";
  import { brightnessPercent, conditionText, degrees, num } from "../lib/format";
  import { hold } from "../lib/hold";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { remote } from "../lib/remote.svelte";
  import { ui } from "../lib/ui.svelte";
  import { CLOCK_STYLES, kindOf } from "../widgets/catalog";
  import WeatherGlyph from "../widgets/WeatherGlyph.svelte";
  import RemotePad from "./RemotePad.svelte";

  let { id }: { id: string } = $props();
  let widget = $derived(widgetById(id));
  let kind = $derived(widget && kindOf(widget.type));
  let entity = $derived(home.live(widget?.entity));
  let title = $derived(widget?.name || home.name(widget?.entity) || kind?.name || "");
  const pretty = (text: unknown) => String(text ?? "").replace(/_/g, " ").replace(/^./, (c) => c.toUpperCase());
  const call = (service: string, data?: Record<string, unknown>) => entity && home.call(entity.id, service, data);
  const close = () => (ui.detail = null);

  // Camera: the other things on the same device (a floodlight, motion detection, a battery).
  let liveView = $state<HTMLImageElement>();
  const related = remote<Entity[]>(
    () => ((widget?.type === "camera" || widget?.type === "remote") && widget.entity ? `/api/related?entity=${encodeURIComponent(widget.entity)}` : null),
    () => null,
    4000,
  );
  let siblings = $derived(Array.isArray(related.data) ? related.data : []);
  // A siren is left out on purpose: it should never be one stray tap away.
  let cameraSwitches = $derived(siblings.filter((e) => (e.id.startsWith("light.") || e.id.startsWith("switch.")) && (e.state === "on" || e.state === "off")));
  const shortName = (item: Entity) => (title && item.name.startsWith(title) ? item.name.slice(title.length).trim() : item.name).replace(/^./, (c) => c.toUpperCase()) || item.name;
  function flip(item: Entity) {
    home.call(item.id, item.state === "on" ? "turn_off" : "turn_on");
    item.state = item.state === "on" ? "off" : "on"; // show it at once; the next refresh confirms it
    setTimeout(related.reload, 1500);
  }
  let cameraFacts = $derived(
    siblings
      .filter((e) => e.id.startsWith("sensor.") && /battery|last_activity|last_motion|last_ding/.test(e.id) && e.state !== "unknown" && e.state !== "unavailable")
      .slice(0, 4)
      .map((e): [string, string] => {
        const when = /last_/.test(e.id) && !Number.isNaN(Date.parse(e.state));
        const value = when ? new Date(e.state).toLocaleString(undefined, { weekday: "short", hour: "numeric", minute: "2-digit" }) : `${e.state}${e.attributes.unit_of_measurement ?? ""}`;
        return [shortName(e), value];
      }),
  );
  /** Open this tile's settings: what it shows, its name, size and style, or remove it. */
  function editThis() {
    // Take the id first: it is read from ui.detail, which closing the card clears.
    const widgetId = id;
    ui.edit = true;
    ui.sheet = { kind: "widget", id: widgetId };
    ui.detail = null;
  }

  // Light
  let brightness = $derived(entity?.state === "on" ? (brightnessPercent(entity) ?? 100) : 0);
  // Climate
  let target = $derived(num(entity?.attributes.temperature));
  let modes = $derived(Array.isArray(entity?.attributes.hvac_modes) ? (entity.attributes.hvac_modes as string[]) : []);
  // Fan
  let speed = $derived(entity?.state === "on" ? (num(entity.attributes.percentage) ?? 100) : 0);
  // Music
  let volume = $derived(Math.round((num(entity?.attributes.volume_level) ?? 0) * 100));
  // Lock and garage
  let isLock = $derived(widget?.type === "lock");
  let secure = $derived(entity?.state === (isLock ? "locked" : "closed"));

  // Energy: the whole day, with the figures worth knowing.
  const history = remote<HistoryPoint[]>(() => (widget?.type === "energy" && widget.entity ? `/api/history?entity=${encodeURIComponent(widget.entity)}` : null));
  let points = $derived(Array.isArray(history.data) ? history.data : []);
  let peak = $derived(points.reduce((max, p) => Math.max(max, p.v), 0));
  let peakAt = $derived(points.find((p) => p.v === peak));
  // Energy so far today: the area under the power curve, in the unit's hours (kW becomes kWh).
  let total = $derived(points.slice(1).reduce((sum, p, i) => sum + ((p.v + points[i]!.v) / 2) * ((p.t - points[i]!.t) / 3600_000), 0));
  let chart = $derived.by(() => {
    if (points.length < 2 || peak <= 0) return null;
    const midnight = new Date(points[0]!.t).setHours(0, 0, 0, 0);
    const xy = points.map((p) => [((p.t - midnight) / 864e5) * 100, 100 - (p.v / peak) * 94] as const);
    const line = xy.map(([x, y], i) => `${i ? "L" : "M"}${x.toFixed(2)} ${y.toFixed(2)}`).join("");
    return { line, area: `${line}L${xy.at(-1)![0].toFixed(2)} 100L${xy[0]![0].toFixed(2)} 100Z` };
  });
  let unit = $derived(String(entity?.attributes.unit_of_measurement ?? ""));
  const round = (n: number) => Math.round(n * 10) / 10;

  // Calendar and list: everything, not just what fits on the tile.
  const events = remote<CalendarEvent[]>(() => (widget?.type === "calendar" && widget.entity ? `/api/events?entity=${encodeURIComponent(widget.entity)}&days=180` : null));
  const list = remote<ListItem[]>(
    () => (widget?.type === "list" && widget.entity ? `/api/list?entity=${encodeURIComponent(widget.entity)}` : null),
    () => home.get(widget?.entity)?.state,
  );
  function tick(item: ListItem) {
    item.done = !item.done;
    void fetch("/api/list/toggle", {
      method: "POST",
      headers: { "content-type": "application/json" },
      body: JSON.stringify({ entity: widget?.entity, item: item.id, done: item.done }),
    }).finally(() => setTimeout(list.reload, 900));
  }
  const day = (event: CalendarEvent) =>
    new Date(event.allDay ? `${event.start.slice(0, 10)}T00:00` : event.start).toLocaleDateString(undefined, { weekday: "short", month: "short", day: "numeric" }) +
    (event.allDay ? "" : `, ${new Date(event.start).toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit" })}`);

  /** The device's own readings, for the cards that have no special layout. */
  let readings = $derived(
    Object.entries(entity?.attributes ?? {})
      .filter(([key, value]) => (typeof value === "number" || typeof value === "string") && !/friendly_name|icon|entity_picture|supported|token|access/.test(key))
      .slice(0, 8),
  );
</script>

<!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_static_element_interactions -->
<div class="scrim" onclick={close}></div>
<div class="card" class:theatre={widget?.type === "camera"} role="dialog" aria-label={title}>
  <header>
    {#if kind}<Icon name={kind.icon} size="2rem" />{/if}
    <div class="titles">
      <h2>{title}</h2>
      <span>{widget?.type === "energy" ? "Today" : entity ? pretty(entity.state) : widget?.entity ? "Unavailable" : (kind?.name ?? "")}</span>
    </div>
    <button class="edit" onclick={editThis}>Edit</button>
    <button class="done" onclick={close}>Done</button>
  </header>

  {#if widget?.type === "light" && entity}
    <label class="slider">
      <span>Brightness <b>{brightness}%</b></span>
      <input type="range" min="0" max="100" value={brightness} style:--at="{brightness}%"
        onchange={(e) => { const v = Number(e.currentTarget.value); v ? call("turn_on", { brightness: Math.round((v / 100) * 255) }) : call("turn_off"); }} />
    </label>
    <div class="row">
      <button class="act" aria-pressed={entity.state === "on"} onclick={() => call("turn_on")}>On</button>
      <button class="act" aria-pressed={entity.state !== "on"} onclick={() => call("turn_off")}>Off</button>
    </div>
  {:else if widget?.type === "climate" && entity}
    <div class="stepper">
      {#if target !== undefined}
      <button aria-label="Lower temperature" disabled={target === undefined} onclick={() => target !== undefined && call("set_temperature", { temperature: target - 1 })}><Icon name="minus" size="1.6rem" /></button>
      <span class="big">{target === undefined ? "--" : Math.round(target)}°</span>
      <button aria-label="Raise temperature" disabled={target === undefined} onclick={() => target !== undefined && call("set_temperature", { temperature: target + 1 })}><Icon name="plus" size="1.6rem" /></button>
      {:else}
        <!-- No single temperature to aim for: the thermostat is off, or is holding a range. -->
        {@const low = num(entity?.attributes.target_temp_low)}
        {@const high = num(entity?.attributes.target_temp_high)}
        {@const inside = num(entity?.attributes.current_temperature)}
        <span class="resting">
          {#if low !== undefined && high !== undefined}
            <span class="big">{Math.round(low)}°–{Math.round(high)}°</span>
            <span class="note">Keeping between these</span>
          {:else}
            <span class="big">{inside === undefined ? "Off" : `${Math.round(inside)}°`}</span>
            <span class="note">{entity?.state === "off" ? "Off. Choose Heat or Cool to set a temperature." : "No temperature set"}</span>
          {/if}
        </span>
      {/if}
    </div>
    {#if modes.length}
      <div class="row wrap">
        {#each modes as mode (mode)}
          <button class="act" aria-pressed={entity.state === mode} onclick={() => call("set_hvac_mode", { hvac_mode: mode })}>{pretty(mode)}</button>
        {/each}
      </div>
    {/if}
    <dl>
      <div><dt>Inside</dt><dd>{num(entity.attributes.current_temperature) === undefined ? "--" : `${Math.round(num(entity.attributes.current_temperature)!)}°`}</dd></div>
      {#if num(entity.attributes.current_humidity) !== undefined}<div><dt>Humidity</dt><dd>{num(entity.attributes.current_humidity)}%</dd></div>{/if}
      {#if entity.attributes.hvac_action}<div><dt>Now</dt><dd>{pretty(entity.attributes.hvac_action)}</dd></div>{/if}
    </dl>
  {:else if widget?.type === "fan" && entity}
    <label class="slider">
      <span>Speed <b>{Math.round(speed)}%</b></span>
      <input type="range" min="0" max="100" step="5" value={speed} style:--at="{speed}%" onchange={(e) => call("set_percentage", { percentage: Number(e.currentTarget.value) })} />
    </label>
    <div class="row">
      <button class="act" aria-pressed={entity.state === "on"} onclick={() => entity?.state !== "on" && call("toggle")}>On</button>
      <button class="act" aria-pressed={entity.state !== "on"} onclick={() => entity?.state === "on" && call("toggle")}>Off</button>
    </div>
    <!-- Whatever else this fan can do: its modes (auto, heat) and turning from side to side. -->
    {#if Array.isArray(entity.attributes.preset_modes) && entity.attributes.preset_modes.length}
      <div class="field">
        <span class="caption">Mode</span>
        <div class="row wrap">
          {#each entity.attributes.preset_modes as mode (mode)}
            <button class="act" aria-pressed={entity.attributes.preset_mode === mode} onclick={() => call("set_preset_mode", { preset_mode: mode })}>{pretty(mode)}</button>
          {/each}
        </div>
      </div>
    {/if}
    {#if typeof entity.attributes.oscillating === "boolean"}
      <div class="field">
        <span class="caption">Rotation</span>
        <div class="row">
          <button class="act" aria-pressed={entity.attributes.oscillating} onclick={() => call("oscillate", { oscillating: true })}>Rotating</button>
          <button class="act" aria-pressed={!entity.attributes.oscillating} onclick={() => call("oscillate", { oscillating: false })}>Still</button>
        </div>
      </div>
    {/if}
  {:else if widget?.type === "vacuum" && entity}
    <div class="row">
      <button class="act" onclick={() => call("start")}>Start</button>
      <button class="act" onclick={() => call("pause")}>Pause</button>
      <button class="act" onclick={() => call("return_to_base")}>Send home</button>
    </div>
    <dl>
      {#if num(entity.attributes.battery_level) !== undefined}<div><dt>Battery</dt><dd>{num(entity.attributes.battery_level)}%</dd></div>{/if}
      {#if entity.attributes.fan_speed}<div><dt>Suction</dt><dd>{pretty(entity.attributes.fan_speed)}</dd></div>{/if}
    </dl>
  {:else if (widget?.type === "lock" || widget?.type === "cover") && entity}
    {#if secure}
      <button class="act danger hold-fill" use:hold={{ ms: 900, onhold: () => call(isLock ? "unlock" : "open_cover") }}>
        Hold to {isLock ? "unlock" : "open"}
      </button>
    {:else}
      <button class="act" onclick={() => call(isLock ? "lock" : "close_cover")}>{isLock ? "Lock" : "Close"}</button>
    {/if}
  {:else if widget?.type === "media" && entity}
    <div class="stepper">
      <button aria-label="Previous track" onclick={() => call("media_previous_track")}><Icon name="previous" size="1.7rem" /></button>
      <button class="play" aria-label={entity.state === "playing" ? "Pause" : "Play"} onclick={() => call("media_play_pause")}><Icon name={entity.state === "playing" ? "pause" : "play"} size="2.2rem" /></button>
      <button aria-label="Next track" onclick={() => call("media_next_track")}><Icon name="next" size="1.7rem" /></button>
    </div>
    <label class="slider">
      <span>Volume <b>{volume}%</b></span>
      <input type="range" min="0" max="100" value={volume} style:--at="{volume}%" onchange={(e) => call("volume_set", { volume_level: Number(e.currentTarget.value) / 100 })} />
    </label>
    {#if entity.attributes.media_title}<dl><div><dt>Playing</dt><dd>{entity.attributes.media_title}</dd></div></dl>{/if}
  {:else if widget?.type === "energy"}
    <div class="now"><span class="big">{num(entity?.state) === undefined ? "--" : round(num(entity?.state)!)}</span><span>{unit} now</span></div>
    {#if chart}
      <svg class="chart" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
        <path d={chart.area} class="area" />
        <path d={chart.line} class="line" vector-effect="non-scaling-stroke" />
      </svg>
      <div class="axis"><span>12 AM</span><span>6 AM</span><span>Noon</span><span>6 PM</span><span>12 AM</span></div>
      <dl>
        <div><dt>Peak today</dt><dd>{round(peak)} {unit}{peakAt ? ` at ${new Date(peakAt.t).toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit" })}` : ""}</dd></div>
        <div><dt>So far today</dt><dd>{round(total)} {unit}h</dd></div>
      </dl>
    {:else}
      <p class="note">{history.failed ? "Today's history can't be read right now." : "No readings yet today."}</p>
    {/if}
  {:else if widget?.type === "weather" && entity}
    <div class="now">
      <WeatherGlyph condition={entity.state} size="4rem" />
      <b>{degrees(entity.attributes.temperature)}</b>
      <span>{conditionText(entity)}</span>
    </div>
    <dl>
      {#if entity.attributes.apparent_temperature !== undefined}<div><dt>Feels like</dt><dd>{degrees(entity.attributes.apparent_temperature)}</dd></div>{/if}
      {#if entity.attributes.humidity !== undefined}<div><dt>Humidity</dt><dd>{Math.round(Number(entity.attributes.humidity))}%</dd></div>{/if}
      {#if entity.attributes.wind_speed !== undefined}<div><dt>Wind</dt><dd>{Math.round(Number(entity.attributes.wind_speed))} {entity.attributes.wind_speed_unit ?? ""}</dd></div>{/if}
    </dl>
    {#if Array.isArray(entity.attributes.forecast)}
      <ul class="days">
        {#each entity.attributes.forecast as day, i (day.date)}
          <li>
            <span>{i === 0 ? "Today" : new Date(`${day.date}T12:00`).toLocaleDateString(undefined, { weekday: "long" })}</span>
            <WeatherGlyph condition={day.condition} size="1.7rem" />
            <span class="rain">{day.rain ? `${day.rain}%` : ""}</span>
            <span class="lo">{degrees(day.low)}</span>
            <b>{degrees(day.high)}</b>
          </li>
        {/each}
      </ul>
    {/if}
  {:else if widget?.type === "camera" && widget.entity}
    <!-- The stream is a run of pictures the browser draws as they arrive. -->
    <img class="live" bind:this={liveView} src="/api/camera?entity={encodeURIComponent(widget.entity)}&live" alt="{title} live view" />
    <div class="row wrap">
      <!-- Whatever the camera itself can do: its light, its motion detection. -->
      {#each cameraSwitches as item (item.id)}
        <button class="act" aria-pressed={item.state === "on"} onclick={() => flip(item)}>
          {shortName(item)}: {item.state === "on" ? "On" : "Off"}
        </button>
      {/each}
      <button class="act" onclick={() => liveView?.requestFullscreen?.()}>Full screen</button>
    </div>
    {#if cameraFacts.length}
      <dl>{#each cameraFacts as [name, value] (name)}<div><dt>{name}</dt><dd>{value}</dd></div>{/each}</dl>
    {/if}
  {:else if widget?.type === "remote" && entity}
    <!-- the player on the same device knows the apps it can open -->
    <RemotePad {entity} player={siblings.find((e) => e.id.startsWith("media_player."))} />
  {:else if widget?.type === "scene" && entity}
    <button class="act" onclick={() => call("turn_on")}>Run scene</button>
  {:else if widget?.type === "clock"}
    <div class="row wrap">
      {#each CLOCK_STYLES as style (style.id)}
        <button class="act" aria-pressed={(widget.style ?? "analog") === style.id} onclick={() => updateWidget(id, { style: style.id })}>{style.name}</button>
      {/each}
    </div>
    <button class="act" onclick={() => { close(); ui.standby = true; }}>Show standby clock</button>
  {:else if widget?.type === "calendar"}
    <ul class="rows">
      {#each events.data ?? [] as event, i (i)}<li><b>{event.title}</b><span>{day(event)}</span></li>{/each}
    </ul>
    {#if !(events.data ?? []).length}<p class="note">{events.failed ? "This calendar can't be read right now." : "Nothing coming up."}</p>{/if}
  {:else if widget?.type === "list"}
    <ul class="rows">
      {#each list.data ?? [] as item (item.id)}
        <li><button class="check" class:done={item.done} aria-pressed={item.done} onclick={() => tick(item)}><i></i><span>{item.title}</span></button></li>
      {/each}
    </ul>
    {#if !(list.data ?? []).length}<p class="note">{list.failed ? "This list can't be read right now." : "The list is empty."}</p>{/if}
  {:else if entity}
    <dl>{#each readings as [key, value] (key)}<div><dt>{pretty(key)}</dt><dd>{value}</dd></div>{/each}</dl>
  {:else}
    <p class="note">Home Assistant can't reach this device right now.</p>
  {/if}
</div>

<style>
  .scrim {
    position: absolute;
    inset: 0;
    z-index: 6;
    background: rgba(0, 0, 10, 0.42);
    animation: fade-in 220ms ease-out;
  }
  .card {
    position: absolute;
    z-index: 7;
    left: 50%;
    top: 50%;
    transform: translate(-50%, -50%);
    box-sizing: border-box;
    width: min(32rem, calc(100% - 2rem));
    max-height: calc(100% - 2rem);
    overflow-y: auto;
    scrollbar-width: none;
    padding: 1.4rem 1.5rem 1.5rem;
    border-radius: var(--r-panel);
    display: flex;
    flex-direction: column;
    gap: 1.15rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline), inset 0 1px 0 rgba(255, 255, 255, 0.1), var(--panel-shadow);
    animation: panel-in 360ms var(--ease-out);
  }
  header {
    display: flex;
    align-items: center;
    gap: 0.9rem;
  }
  .titles {
    flex: 1;
    min-width: 0;
  }
  h2 {
    margin: 0;
    font-size: 1.3125rem;
    font-weight: 700;
    letter-spacing: -0.015em;
    line-height: 1.15;
  }
  .titles span,
  .note,
  dt,
  .axis,
  .rows span {
    font-size: 0.9rem;
    color: var(--label-2);
  }
  .note {
    margin: 0;
  }
  .edit {
    height: 2.25rem;
    padding: 0 0.95rem;
    border-radius: var(--r-control);
    background: var(--fill);
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .done {
    height: 2.25rem;
    padding: 0 1.05rem;
    border-radius: var(--r-control);
    background: var(--accent);
    color: #fff;
    font-size: 0.9375rem;
    font-weight: 600;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.22);
  }
  .now {
    display: flex;
    align-items: center;
    gap: 1rem;
  }
  .now b {
    font-family: var(--font-rounded);
    font-size: 4rem;
    line-height: 1;
    font-weight: 600;
  }
  .now span {
    font-size: 1.25rem;
    font-weight: 600;
    color: rgba(255, 255, 255, 0.78);
  }
  .days {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    flex-direction: column;
  }
  .days li {
    display: grid;
    grid-template-columns: 1fr 2rem 3rem 3rem 3rem;
    align-items: center;
    gap: 0.5rem;
    padding: 0.45rem 0;
    border-top: 1px solid rgba(255, 255, 255, 0.1);
    font-size: 1.0625rem;
    font-weight: 600;
  }
  .days .rain {
    color: #7cc4ff;
    font-size: 0.875rem;
  }
  .days .lo {
    color: rgba(255, 255, 255, 0.6);
    text-align: right;
  }
  .days b {
    text-align: right;
  }
  .field {
    display: flex;
    flex-direction: column;
    gap: 0.4rem;
  }
  .caption {
    padding-left: 0.15rem;
    font-size: 0.8125rem;
    font-weight: 600;
    color: var(--label-2);
  }
  .row {
    display: flex;
    gap: 0.6rem;
  }
  .row.wrap {
    flex-wrap: wrap;
  }
  .act {
    position: relative;
    overflow: hidden;
    flex: 1;
    min-width: 5.5rem;
    min-height: 2.875rem;
    padding: 0 1rem;
    border-radius: 0.85rem;
    background: var(--fill);
    font-size: 0.9375rem;
    font-weight: 600;
    transition: background 160ms ease, color 160ms ease;
  }
  .act[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
    box-shadow: 0 1px 3px rgba(0, 0, 0, 0.3);
  }
  .act.danger {
    background: rgba(255, 159, 10, 0.3);
  }
  /* A wide bar you can drag: filled up to the current value. */
  .slider {
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
    font-size: 0.9375rem;
    color: rgba(255, 255, 255, 0.72);
  }
  .slider b {
    color: #fff;
  }
  input[type="range"] {
    appearance: none;
    -webkit-appearance: none;
    width: 100%;
    height: 3.25rem;
    margin: 0;
    border-radius: 1rem;
    background: linear-gradient(90deg, #f5f5f8 0 var(--at, 0%), var(--fill) var(--at, 0%) 100%);
    box-shadow: inset 0 0 0 0.5px rgba(255, 255, 255, 0.08);
    cursor: pointer;
  }
  input[type="range"]::-webkit-slider-thumb {
    -webkit-appearance: none;
    width: 1px;
    height: 3.25rem;
  }
  input[type="range"]::-moz-range-thumb {
    width: 1px;
    height: 3.5rem;
    border: 0;
    background: none;
  }
  .stepper {
    display: flex;
    align-items: center;
    justify-content: center;
    gap: 1.5rem;
  }
  .stepper button {
    width: 3.75rem;
    height: 3.75rem;
    border-radius: 50%;
    background: rgba(255, 255, 255, 0.13);
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .stepper button:disabled {
    opacity: 0.35;
  }
  .stepper .play {
    width: 4.75rem;
    height: 4.75rem;
    background: #fff;
    color: #1c1c1e;
  }
  .big {
    font-family: var(--font-rounded);
    font-size: 5rem;
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .now {
    display: flex;
    align-items: baseline;
    gap: 0.6rem;
    font-size: 1.25rem;
    font-weight: 600;
  }
  /* A camera gets nearly the whole screen. */
  .card.theatre {
    width: min(78rem, calc(100% - 2rem));
  }
  .card.theatre .live {
    aspect-ratio: auto;
    max-height: 70cqh;
    object-fit: contain;
  }
  .live {
    width: 100%;
    aspect-ratio: 16 / 9;
    border-radius: 1.2rem;
    object-fit: cover;
    background: #0d0f14;
  }
  .chart {
    width: 100%;
    height: 11rem;
  }
  .area {
    fill: rgba(255, 214, 10, 0.3);
  }
  .line {
    fill: none;
    stroke: #ffd60a;
    stroke-width: 2.5px;
    stroke-linejoin: round;
  }
  .axis {
    display: flex;
    justify-content: space-between;
    margin-top: -0.8rem;
    font-size: 0.8125rem;
  }
  dl {
    margin: 0;
    display: grid;
    grid-template-columns: repeat(auto-fit, minmax(8rem, 1fr));
    gap: 0.9rem 1rem;
  }
  dd {
    margin: 0;
    font-size: 1.125rem;
    font-weight: 600;
  }
  .rows {
    margin: 0;
    padding: 0;
    list-style: none;
    display: flex;
    flex-direction: column;
  }
  .rows li {
    min-height: 2.9rem;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1rem;
    border-bottom: 1px solid rgba(255, 255, 255, 0.1);
    font-size: 1.0625rem;
  }
  .rows li:last-child {
    border-bottom: 0;
  }
  .check {
    flex: 1;
    min-height: 2.9rem;
    padding: 0;
    background: none;
    display: flex;
    align-items: center;
    gap: 0.75rem;
    text-align: left;
    font-size: 1.0625rem;
    font-weight: 600;
  }
  .check i {
    width: 1.4rem;
    height: 1.4rem;
    border-radius: 50%;
    box-shadow: inset 0 0 0 2px rgba(255, 255, 255, 0.85);
  }
  .check.done i {
    background: #fff;
    box-shadow: none;
  }
  .check.done span {
    opacity: 0.55;
    text-decoration: line-through;
  }
  .resting {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.25rem;
  }
  .resting .note {
    font-size: 0.95rem;
    color: var(--label-2);
  }
</style>
