<script lang="ts">
  // Where the weather is for. Hearth fetches it itself, so a home with no weather source in
  // Home Assistant still has weather on its tiles and standby faces.
  import { board, saveBoard } from "../lib/board.svelte";
  import { home } from "../lib/home.svelte";

  interface Found {
    name: string;
    latitude: number;
    longitude: number;
  }
  const OWN = "weather.hearth";

  let layout = $derived(board.layout);
  let place = $derived(layout?.weather);
  let query = $state("");
  let found = $state<Found[] | null>(null);
  let busy = $state(false);
  let note = $state<string | null>(null);

  async function search() {
    if (query.trim().length < 2) return;
    busy = true;
    note = null;
    found = await fetch(`/api/weather/search?q=${encodeURIComponent(query.trim())}`).then((r) => r.json()).catch(() => []);
    if (!found?.length) note = "No place by that name. Try a nearby city.";
    busy = false;
  }

  async function useHome() {
    busy = true;
    note = null;
    const here: Found | null = await fetch("/api/weather/home").then((r) => r.json()).catch(() => null);
    busy = false;
    if (here) choose(here);
    else note = "Home Assistant has no location set. Search for your city instead.";
  }

  async function choose(next: Found) {
    if (!layout) return;
    layout.weather = { ...next, unit: place?.unit ?? "F" };
    // Standby faces and weather tiles follow this unless the home has a weather source of its own.
    if (!layout.context.weather || layout.context.weather === OWN) layout.context.weather = OWN;
    found = null;
    query = "";
    await saveBoard();
    await home.loadWeather();
  }

  async function setUnit(unit: "F" | "C") {
    if (!layout?.weather) return;
    layout.weather.unit = unit;
    await saveBoard();
    await home.loadWeather();
  }

  async function remove() {
    if (!layout) return;
    layout.weather = undefined;
    if (layout.context.weather === OWN) layout.context.weather = undefined;
    await saveBoard();
    await home.loadWeather();
  }
</script>

<div class="group">
  <span class="label">Weather</span>
  {#if place}
    <div class="row current">
      <p class="note"><span class="dot"></span>Showing weather for <b>{place.name}</b></p>
      <div class="segments unit">
        <button aria-pressed={place.unit === "F"} onclick={() => setUnit("F")}>°F</button>
        <button aria-pressed={place.unit === "C"} onclick={() => setUnit("C")}>°C</button>
      </div>
      <button class="plain" onclick={remove}>Remove</button>
    </div>
  {/if}
  <form class="row" onsubmit={(event) => { event.preventDefault(); void search(); }}>
    <input type="text" placeholder={place ? "Change to another city" : "City or town"} bind:value={query} />
    <button class="plain" disabled={busy || query.trim().length < 2}>Search</button>
    <button class="plain" type="button" disabled={busy} onclick={useHome}>Use my home's location</button>
  </form>
  {#if found?.length}
    <div class="found">
      {#each found as option (option.name + option.latitude)}
        <button onclick={() => choose(option)}>{option.name}</button>
      {/each}
    </div>
  {/if}
  {#if note}<p class="note warn">{note}</p>{/if}
  {#if !place}
    <p class="note small">Hearth looks the weather up from Open-Meteo. Only the place's rough position is sent, to the nearest kilometre or so.</p>
  {/if}
</div>

<style>
  .row {
    display: flex;
    gap: 0.5rem;
    align-items: center;
    flex-wrap: wrap;
  }
  .row input {
    flex: 1;
    min-width: 10rem;
  }
  .current .note {
    flex: 1;
    min-width: 12rem;
  }
  .note {
    margin: 0;
    font-size: 1rem;
    line-height: 1.35;
    color: rgba(255, 255, 255, 0.78);
  }
  .note.small {
    font-size: 0.875rem;
  }
  .note.warn {
    color: #ffb340;
  }
  .note b {
    color: #fff;
  }
  .dot {
    display: inline-block;
    width: 0.65rem;
    height: 0.65rem;
    margin-right: 0.5rem;
    border-radius: 50%;
    background: var(--green);
  }
  .unit {
    width: 7rem;
  }
  .found {
    display: flex;
    flex-direction: column;
    gap: 0.3rem;
  }
  .found button {
    min-height: 2.75rem;
    padding: 0 0.9rem;
    border-radius: 0.8rem;
    background: rgba(255, 255, 255, 0.1);
    text-align: left;
    font-size: 1rem;
    font-weight: 600;
  }
</style>
