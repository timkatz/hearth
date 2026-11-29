<script lang="ts">
  // The whole day as one curve: above the horizon line while the sun is up, below it at
  // night, with the sun sitting on the curve at the current time. Solar production,
  // sunrise, sunset and day length are set out underneath.
  import { clockStyle } from "../../lib/format";
  import { num, timeText } from "../../lib/format";
  import { home } from "../../lib/home.svelte";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();

  const HORIZON = 62; // where the horizon sits, as a percentage of the chart's height
  const DAY_PEAK = 50; // how far the curve rises above it at solar noon
  const NIGHT_DIP = 24; // and how far it sinks below at solar midnight

  let sun = $derived(home.get(context.sun));
  const hourOf = (iso: unknown, fallback: number) => {
    const date = new Date(String(iso));
    return Number.isNaN(date.getTime()) ? fallback : date.getHours() + date.getMinutes() / 60;
  };
  // Home Assistant gives the next rising and setting; their time of day is close enough for today.
  let rise = $derived(hourOf(sun?.attributes.next_rising, 6.5));
  let set = $derived(hourOf(sun?.attributes.next_setting, 18));
  let hour = $derived(now.getHours() + now.getMinutes() / 60);
  let up = $derived(hour >= rise && hour < set);

  /** Height of the sun at an hour of the day, in chart percent (smaller is higher). */
  function heightAt(h: number, riseAt: number, setAt: number): number {
    if (h >= riseAt && h < setAt) return HORIZON - DAY_PEAK * Math.sin((Math.PI * (h - riseAt)) / (setAt - riseAt));
    const night = 24 - (setAt - riseAt);
    const into = h >= setAt ? h - setAt : h + 24 - setAt;
    return HORIZON + NIGHT_DIP * Math.sin((Math.PI * into) / night);
  }

  const STEPS = 144;
  let points = $derived(Array.from({ length: STEPS + 1 }, (_, i) => [(i / STEPS) * 100, heightAt((i / STEPS) * 24, rise, set)] as const));
  let line = $derived(points.map(([x, y], i) => `${i ? "L" : "M"}${x.toFixed(2)} ${y.toFixed(2)}`).join(""));
  // The daylight part of the curve, closed along the horizon so it can be filled.
  let daylight = $derived.by(() => {
    const day = points.filter(([x]) => x >= (rise / 24) * 100 && x <= (set / 24) * 100);
    if (day.length < 2) return "";
    return `M${(rise / 24) * 100} ${HORIZON}` + day.map(([x, y]) => `L${x.toFixed(2)} ${y.toFixed(2)}`).join("") + `L${(set / 24) * 100} ${HORIZON}Z`;
  });

  let sunX = $derived((hour / 24) * 100);
  let sunY = $derived(heightAt(hour, rise, set));

  const clock = (h: number) => {
    const d = new Date(now);
    d.setHours(Math.floor(h), Math.round((h % 1) * 60), 0, 0);
    return d.toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit", hour12: !clockStyle.hour24 });
  };
  let dayLength = $derived.by(() => {
    const minutes = Math.round((set - rise) * 60);
    return `${Math.floor(minutes / 60)}h ${minutes % 60}m`;
  });

  let solar = $derived(home.live(context.solarPower));
  let power = $derived(num(solar?.state));
  let unit = $derived(String(solar?.attributes.unit_of_measurement ?? ""));

  // The sky: gold within an hour of sunrise or sunset, blue by day, deep navy at night.
  let sky = $derived(Math.abs(hour - rise) < 1 || Math.abs(hour - set) < 1 ? "golden" : up ? "day" : "night");
</script>

<div class="sb {sky}">
  <header>
    <div>
      <div class="time">{timeText(now)}</div>
      <div class="sub">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
    </div>
    {#if power !== undefined}
      <div class="power">
        <div class="value">{Math.round(power * 10) / 10}<small>{unit}</small></div>
        <div class="sub">Solar now</div>
      </div>
    {/if}
  </header>

  <div class="chart">
    <svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
      <defs>
        <linearGradient id="solar-fill" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#ffd60a" stop-opacity="0.55" />
          <stop offset="1" stop-color="#ffd60a" stop-opacity="0" />
        </linearGradient>
      </defs>
      <path d={daylight} fill="url(#solar-fill)" />
      <line x1="0" x2="100" y1={HORIZON} y2={HORIZON} class="horizon" vector-effect="non-scaling-stroke" />
      <path d={line} class="curve" vector-effect="non-scaling-stroke" />
    </svg>
    <span class="mark" style:left="{(rise / 24) * 100}%" style:top="{HORIZON}%"></span>
    <span class="mark" style:left="{(set / 24) * 100}%" style:top="{HORIZON}%"></span>
    <span class="sun" class:down={!up} style:left="{sunX}%" style:top="{sunY}%"></span>
  </div>

  <footer>
    <div><b>{clock(rise)}</b><span>Sunrise</span></div>
    <div><b>{dayLength}</b><span>Daylight</span></div>
    <div><b>{clock(set)}</b><span>Sunset</span></div>
  </footer>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 5cqh 5cqw;
    display: flex;
    flex-direction: column;
    gap: 2cqh;
    background: linear-gradient(180deg, #1c5fb8 0%, #4c9be6 62%, #17447f 62%, #0e2c57 100%);
  }
  .sb.golden {
    background: linear-gradient(180deg, #3b3f9a 0%, #f08a4b 62%, #5a2f4f 62%, #2a1838 100%);
  }
  .sb.night {
    background: linear-gradient(180deg, #060a1f 0%, #16255a 62%, #0a1230 62%, #050818 100%);
  }
  header {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
  }
  .time,
  .value {
    font-family: var(--font-rounded);
    font-size: min(17cqh, 11cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .power {
    text-align: right;
  }
  .value {
    color: #ffd60a;
  }
  .value small {
    margin-left: 0.5cqw;
    font-size: 0.36em;
    letter-spacing: 0;
  }
  .sub {
    font-size: max(3.8cqh, 1rem);
    font-weight: 600;
    opacity: 0.85;
  }
  .chart {
    position: relative;
    flex: 1;
    min-height: 0;
    /* the chart runs edge to edge; only the text keeps the margins */
    margin: 0 -5cqw;
  }
  svg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
  }
  .curve {
    fill: none;
    stroke: rgba(255, 255, 255, 0.85);
    stroke-width: 0.5cqh;
    stroke-linecap: round;
  }
  .horizon {
    stroke: rgba(255, 255, 255, 0.4);
    stroke-width: 0.25cqh;
  }
  .mark,
  .sun {
    position: absolute;
    border-radius: 50%;
    transform: translate(-50%, -50%);
  }
  .mark {
    width: 1.6cqh;
    height: 1.6cqh;
    background: #fff;
  }
  .sun {
    width: 7cqh;
    height: 7cqh;
    background: #ffd60a;
    box-shadow:
      0 0 0 2.4cqh rgba(255, 214, 10, 0.2),
      0 0 9cqh 3cqh rgba(255, 214, 10, 0.5);
  }
  /* Below the horizon the sun is only an outline. */
  .sun.down {
    background: #0a1230;
    box-shadow: inset 0 0 0 0.5cqh rgba(255, 255, 255, 0.7);
  }
  footer {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    text-align: center;
  }
  footer div {
    display: flex;
    flex-direction: column;
  }
  footer b {
    font-size: max(5.4cqh, 1.1rem);
    font-weight: 700;
    font-variant-numeric: tabular-nums;
  }
  footer span {
    font-size: max(3.4cqh, 0.9rem);
    font-weight: 600;
    opacity: 0.8;
  }
  footer div:first-child {
    text-align: left;
    align-items: flex-start;
  }
  footer div:last-child {
    text-align: right;
    align-items: flex-end;
  }
</style>
