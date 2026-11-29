<script lang="ts">
  // Energy, in one of four looks: the flow between solar, grid, battery and home (the default),
  // the day's totals, the day by hour, or the live power reading with its curve.
  import type { Widget } from "../../../shared/layout";
  import type { EnergyDay, HistoryPoint } from "../../../shared/protocol";
  import { num } from "../lib/format";
  import { home } from "../lib/home.svelte";
  import { remote } from "../lib/remote.svelte";
  import EnergyFlow from "./EnergyFlow.svelte";

  let { widget }: { widget: Widget } = $props();
  const STYLES = ["flow", "totals", "bars", "curve"];
  let style = $derived(STYLES.includes(widget.style ?? "") ? widget.style! : "flow");
  let title = $derived(widget.name || "Energy");

  // Today's energy by source, for the first three looks.
  const energy = remote<EnergyDay>(() => (style === "curve" ? null : "/api/energy"), () => style);
  let day = $derived(energy.data && typeof energy.data.solar === "number" ? energy.data : null);
  const kwh = (n: number) => (n >= 100 ? Math.round(n) : Math.round(n * 10) / 10);
  let rows = $derived(
    day
      ? [
          { name: "Solar", value: day.solar, color: "#ffb340" },
          { name: "Home used", value: day.home, color: "#ffffff" },
          { name: "From grid", value: day.gridIn, color: "#64a8ff" },
          { name: "To grid", value: day.gridOut, color: "#b98cff" },
          { name: "Battery charged", value: day.batteryIn, color: "#ff7eb6" },
          { name: "Battery used", value: day.batteryOut, color: "#5fd6c0" },
        ].filter((row) => row.value > 0 || row.name === "Solar" || row.name === "Home used")
      : [],
  );
  // By hour: what came in stacked above the line, what went out below it.
  let bars = $derived.by(() => {
    if (!day?.hours.length) return null;
    const up = (h: EnergyDay["hours"][number]) => h.solar + h.gridIn + h.batteryOut;
    const down = (h: EnergyDay["hours"][number]) => h.gridOut + h.batteryIn;
    const top = Math.max(...day.hours.map(up), 0.1);
    const bottom = Math.max(...day.hours.map(down), 0);
    const scale = 96 / (top + bottom);
    const zero = 2 + top * scale;
    return {
      zero,
      hours: day.hours.map((h) => {
        const x = (new Date(h.t).getHours() / 24) * 100 + 0.6;
        const stack = (parts: [number, string][], direction: 1 | -1) => {
          let edge = zero;
          return parts.filter(([value]) => value > 0).map(([value, color]) => {
            const height = value * scale;
            const y = direction === 1 ? edge - height : edge;
            edge += direction === 1 ? -height : height;
            return { x, y, height, color };
          });
        };
        return [...stack([[h.solar, "#ffb340"], [h.gridIn, "#64a8ff"], [h.batteryOut, "#5fd6c0"]], 1), ...stack([[h.gridOut, "#b98cff"], [h.batteryIn, "#ff7eb6"]], -1)];
      }).flat(),
    };
  });

  // The live reading and its curve, for the fourth look.
  let sensor = $derived(home.live(widget.entity));
  let value = $derived(num(sensor?.state));
  let unit = $derived(String(sensor?.attributes.unit_of_measurement ?? ""));
  const DAY_MS = 24 * 3600 * 1000;
  const history = remote<HistoryPoint[]>(() => (style === "curve" && widget.entity ? `/api/history?entity=${encodeURIComponent(widget.entity)}` : null), () => style);
  let points = $derived(Array.isArray(history.data) ? history.data : []);
  let peak = $derived(points.reduce((max, p) => Math.max(max, p.v), 0));
  let curve = $derived.by(() => {
    if (points.length < 2 || peak <= 0) return null;
    const midnight = new Date(points[0]!.t).setHours(0, 0, 0, 0);
    const xy = points.map((p) => [((p.t - midnight) / DAY_MS) * 100, 100 - (p.v / peak) * 92] as const);
    const line = xy.map(([x, y], i) => `${i ? "L" : "M"}${x.toFixed(2)} ${y.toFixed(2)}`).join("");
    return { line, area: `${line}L${xy.at(-1)![0].toFixed(2)} 100L${xy[0]![0].toFixed(2)} 100Z` };
  });
  const round = (n: number) => Math.round(n * 10) / 10;
</script>

<section class="tile {style}" aria-label={title}>
  {#if style === "curve"}
    <div class="head">
      <span class="tile-label"><span class="tile-name">{title}</span><span class="tile-state">{sensor ? "Now" : "Unavailable"}</span></span>
      <span class="value">{value === undefined ? "--" : round(value)}<small>{unit}</small></span>
    </div>
    {#if curve}
      <div class="chart">
        <svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
          <path d={curve.area} fill="rgba(255,255,255,0.28)" />
          <path d={curve.line} fill="none" stroke="#fff" stroke-width="2.5" stroke-linejoin="round" vector-effect="non-scaling-stroke" />
        </svg>
      </div>
      <div class="foot"><span>Today</span><span>Peak {round(peak)} {unit}</span></div>
    {/if}
  {:else}
    <div class="head">
      <span class="tile-label"><span class="tile-name">{title}</span><span class="tile-state">{day ? "Today" : energy.failed ? "Unavailable" : "Loading"}</span></span>
      {#if day && style !== "flow"}<span class="value">{kwh(day.solar)}<small>kWh solar</small></span>{/if}
    </div>
    {#if day}
      <!-- Shown instead of the picture when the tile is only one row high. -->
      <div class="mini">
        <span><b>{kwh(day.solar)}</b>Solar</span>
        <span><b>{kwh(day.home)}</b>Home</span>
        <span><b>{kwh(day.gridIn)}</b>From grid</span>
        <span><b>{kwh(day.gridOut)}</b>To grid</span>
      </div>
    {/if}
    {#if day && style === "flow"}
      <div class="chart flowchart"><EnergyFlow {day} /></div>
    {:else if day && style === "totals"}
      <ul>
        {#each rows as row (row.name)}
          <li><i style:background={row.color}></i><span>{row.name}</span><b>{kwh(row.value)} kWh</b></li>
        {/each}
      </ul>
    {:else if bars}
      <div class="chart">
        <svg viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
          {#each bars.hours as bar, i (i)}<rect x={bar.x} y={bar.y} width="3" height={bar.height} rx="0.6" fill={bar.color} />{/each}
          <line x1="0" x2="100" y1={bars.zero} y2={bars.zero} stroke="rgba(255,255,255,0.55)" stroke-width="1" vector-effect="non-scaling-stroke" />
        </svg>
      </div>
      <div class="foot"><span>12 AM</span><span>Noon</span><span>12 AM</span></div>
    {/if}
  {/if}
</section>

<style>
  .tile {
    container-type: size;
    align-items: stretch;
    justify-content: space-between;
    padding: 1.1rem 1.2rem 1rem;
    gap: 0.5rem;
    text-align: left;
  }
  .head {
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    gap: 0.5rem;
  }
  .value {
    font-family: var(--font-rounded);
    font-size: min(3.4rem, 28cqh);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    white-space: nowrap;
    font-variant-numeric: tabular-nums;
  }
  small {
    margin-left: 0.25rem;
    font-size: 0.32em;
    letter-spacing: 0;
  }
  .chart {
    flex: 1;
    min-height: 0;
    margin: 0 -1.2rem;
  }
  .chart.flowchart {
    margin: -0.5rem 0 0;
  }
  .chart svg {
    width: 100%;
    height: 100%;
  }
  .foot {
    display: flex;
    justify-content: space-between;
    font-size: 0.9375rem;
    font-weight: 600;
    color: var(--ink-2);
  }
  ul {
    flex: 1;
    min-height: 0;
    margin: 0;
    padding: 0;
    list-style: none;
    display: flex;
    flex-direction: column;
    justify-content: space-evenly;
    overflow: hidden;
  }
  li {
    display: flex;
    align-items: center;
    gap: 0.6rem;
    font-size: 1.0625rem;
    font-weight: 600;
  }
  li i {
    width: 0.8rem;
    height: 0.8rem;
    border-radius: 50%;
    flex-shrink: 0;
  }
  li span {
    flex: 1;
  }
  li b {
    font-weight: 700;
    font-variant-numeric: tabular-nums;
  }
  .mini {
    display: none;
  }
  /* One row high: no room for a picture, so the day's figures in a line, as many as fit. */
  @container (max-height: 12rem) {
    .chart,
    .foot,
    ul,
    .head .value {
      display: none;
    }
    .tile:not(.curve) .mini {
      flex: 1;
      display: flex;
      align-items: center;
      justify-content: space-between;
      gap: 0.75rem;
    }
    .mini span {
      display: flex;
      flex-direction: column;
      font-size: 0.9375rem;
      font-weight: 600;
      color: var(--ink-2);
      white-space: nowrap;
    }
    .mini b {
      font-family: var(--font-rounded);
      font-size: 2rem;
      line-height: 1.05;
      font-weight: 700;
      color: var(--ink);
      font-variant-numeric: tabular-nums;
    }
    /* the live-power look keeps its one big reading */
    .curve .head {
      flex-direction: column-reverse;
      align-items: center;
      text-align: center;
      margin: auto 0;
    }
    .curve .head .value {
      display: block;
    }
  }
  /* A single small tile has room for solar and home only; a narrower one still, just solar. */
  @container (max-height: 12rem) and (max-width: 20rem) {
    .mini span:nth-child(n + 3) {
      display: none;
    }
  }
  @container (max-height: 12rem) and (max-width: 11rem) {
    .mini span:nth-child(n + 2) {
      display: none;
    }
  }
</style>
