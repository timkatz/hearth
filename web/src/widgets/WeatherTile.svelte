<script lang="ts">
  // The weather outside: now, today's high and low, and the days ahead when there is room.
  import type { Widget } from "../../../shared/layout";
  import { board } from "../lib/board.svelte";
  import { conditionText, degrees } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import { ui } from "../lib/ui.svelte";
  import WeatherGlyph from "./WeatherGlyph.svelte";

  let { widget }: { widget: Widget } = $props();
  // With no source chosen for the tile, it shows the home's own weather.
  let weather = $derived(home.live(widget.entity ?? board.layout?.context.weather));
  let days = $derived(Array.isArray(weather?.attributes.forecast) ? (weather.attributes.forecast as { date: string; condition: string; high: number; low: number }[]) : []);
  const dayName = (date: string, i: number) => (i === 0 ? "Today" : new Date(`${date}T12:00`).toLocaleDateString(undefined, { weekday: "short" }));
</script>

{#if weather}
  <section class="tile" aria-label="Weather">
    <div class="now">
      <WeatherGlyph condition={weather.state} size="2.6rem" />
      <span class="temp">{degrees(weather.attributes.temperature)}</span>
      <span class="tile-label">
        <span class="tile-name">{widget.name || weather.name}</span>
        <span class="tile-state">
          {conditionText(weather)}{#if weather.attributes.high !== undefined}<span class="range"> · {degrees(weather.attributes.high)} / {degrees(weather.attributes.low)}</span>{/if}
        </span>
      </span>
    </div>
    <!-- Shown when the tile is large enough to have a middle. -->
    <dl class="facts">
      {#if weather.attributes.apparent_temperature !== undefined}<div><dt>Feels like</dt><dd>{degrees(weather.attributes.apparent_temperature)}</dd></div>{/if}
      {#if weather.attributes.humidity !== undefined}<div><dt>Humidity</dt><dd>{Math.round(Number(weather.attributes.humidity))}%</dd></div>{/if}
      {#if weather.attributes.wind_speed !== undefined}<div><dt>Wind</dt><dd>{Math.round(Number(weather.attributes.wind_speed))} {weather.attributes.wind_speed_unit ?? ""}</dd></div>{/if}
    </dl>
    {#if days.length}
      <ul>
        {#each days.slice(1) as day, i (day.date)}
          <li>
            <span class="day">{dayName(day.date, i + 1)}</span>
            <WeatherGlyph condition={day.condition} size="1.6rem" />
            <span class="hi">{degrees(day.high)}</span>
            <span class="lo">{degrees(day.low)}</span>
          </li>
        {/each}
      </ul>
    {/if}
  </section>
{:else}
  <button class="tile setup" onclick={() => (ui.sheet = { kind: "settings" })}>
    <WeatherGlyph condition="partlycloudy" size="2.4rem" />
    <span class="tile-label">
      <span class="tile-name">Weather</span>
      <span class="tile-state">Choose a place in Settings</span>
    </span>
  </button>
{/if}

<style>
  .tile {
    container-type: size;
    align-items: stretch;
    justify-content: space-between;
    padding: 1rem 1.1rem;
    gap: 0.6rem;
    text-align: left;
  }
  .tile.setup {
    align-items: center;
    justify-content: center;
    text-align: center;
  }
  .now {
    display: flex;
    align-items: center;
    gap: 0.7rem;
    min-width: 0;
  }
  .temp {
    font-family: var(--font-rounded);
    font-size: 2.9rem;
    line-height: 1;
    font-weight: 600;
    letter-spacing: -0.02em;
  }
  .tile-label {
    margin-left: auto;
    text-align: right;
  }
  ul {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    justify-content: space-between;
    gap: 0.4rem;
  }
  li {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.15rem;
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .day,
  .lo {
    color: var(--ink-2);
  }
  .facts {
    display: none;
    margin: 0;
  }
  /* Large: the reading grows, and what it feels like, the humidity and the wind fill the middle. */
  @container (min-width: 16.01rem) and (min-height: 14rem) {
    .now :global(svg) {
      width: 4rem;
      height: 4rem;
    }
    .temp {
      font-size: 4.6rem;
    }
    .facts {
      display: flex;
      justify-content: space-between;
      gap: 0.75rem;
      padding: 0.7rem 0;
      border-top: 1px solid rgba(255, 255, 255, 0.14);
      border-bottom: 1px solid rgba(255, 255, 255, 0.14);
    }
    .facts dt {
      font-size: 0.875rem;
      font-weight: 600;
      color: var(--ink-2);
    }
    .facts dd {
      margin: 0;
      font-family: var(--font-rounded);
      font-size: 1.5rem;
      font-weight: 600;
    }
  }
  /* One row high: now on the left, the next few days in a line on the right. */
  @container (max-height: 12rem) {
    .tile {
      flex-direction: row;
      align-items: center;
      gap: 1rem;
    }
    .tile-label {
      display: none;
    }
    ul {
      flex: 1;
    }
    li:nth-child(n + 5) {
      display: none;
    }
    .lo {
      display: none;
    }
  }
  /* A single small tile: just the picture, the temperature and the high and low. */
  @container (max-width: 16rem) {
    .tile {
      flex-direction: column;
      align-items: center;
      justify-content: center;
      text-align: center;
    }
    ul {
      display: none;
    }
    .now {
      flex-direction: column;
      gap: 0.2rem;
    }
    .tile-label {
      display: flex;
      margin: 0;
      text-align: center;
    }
    .tile-name,
    .range {
      display: none;
    }
    .temp {
      font-size: 2.4rem;
    }
  }
  /* A tall narrow tile has the height for the days as a list. */
  @container (max-width: 16rem) and (min-height: 14rem) {
    ul {
      display: flex;
      flex-direction: column;
      align-self: stretch;
      gap: 0.35rem;
    }
    li {
      flex-direction: row;
      justify-content: space-between;
    }
    li:nth-child(n + 5) {
      display: none;
    }
  }
</style>
