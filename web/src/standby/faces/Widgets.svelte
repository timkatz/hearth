<script lang="ts">
  // Four small widgets on a calm color. Which widget sits in each corner is chosen per face.
  import { timeText } from "../../lib/format";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  const DEFAULTS = ["date", "analog", "music", "weather"];
  // Slots choose what is shown here, so nothing is hidden on top of that.
  let s = $derived(summary({ ...context, hide: [] }));
  let slots = $derived(DEFAULTS.map((fallback, i) => context.slots?.[i] ?? fallback));
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const ticks = Array.from({ length: 60 }, (_, i) => i);
</script>

<div class="sb" class:tinted={context.tinted}>
  <div class="grid">
    {#each slots as slot, i (i)}
      <div class="cell">
        {#if slot === "date"}
          <span class="label"><b>{now.toLocaleDateString(undefined, { weekday: "short" })}</b> {now.toLocaleDateString(undefined, { month: "short" })}</span>
          <span class="day">{now.getDate()}</span>
        {:else if slot === "analog"}
          <svg viewBox="-100 -100 200 200" aria-hidden="true">
            <circle r="96" fill="#f4f6f5" />
            {#each ticks as t (t)}
              <line y1="-90" y2={t % 5 === 0 ? -76 : -84} stroke="#1d2a26" stroke-width={t % 5 === 0 ? 2.6 : 1} transform="rotate({t * 6})" />
            {/each}
            <line y1="10" y2="-48" stroke="#1d2a26" stroke-width="6" stroke-linecap="round" transform="rotate({hours * 30})" />
            <line y1="10" y2="-78" stroke="#1d2a26" stroke-width="4" stroke-linecap="round" transform="rotate({minutes * 6})" />
            <line y1="18" y2="-84" stroke="#ff9f0a" stroke-width="1.6" transform="rotate({now.getSeconds() * 6})" />
            <circle r="4" fill="#ff9f0a" />
          </svg>
        {:else if slot === "time"}
          <span class="big">{timeText(now)}</span>
          <span class="label">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
        {:else if slot === "weather"}
          <span class="big">{s.temperature ?? "–"}</span>
          <span class="label">{s.condition ?? "No weather"}</span>
        {:else if slot === "inside"}
          <span class="big">{s.inside ?? "–"}</span>
          <span class="label">Inside</span>
        {:else if slot === "music"}
          <span class="label">{s.playing ? "Playing" : "Music"}</span>
          <span class="value">{s.playing ?? "Not playing"}</span>
        {:else if slot === "next"}
          <span class="label">Next</span>
          <span class="value">{s.next ?? "Nothing coming up"}</span>
        {:else if slot === "solar"}
          <span class="big small">{s.solar ?? "–"}</span>
          <span class="label">Solar now</span>
        {:else if slot === "doors"}
          <span class="label">Doors</span>
          <span class="value">{s.doors ?? "No locks"}</span>
        {/if}
      </div>
    {/each}
  </div>
</div>

<style>
  .sb {
    --ink: #1d2a26;
    --soft: #4c625b;
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #a7bcb4;
    color: var(--ink);
  }
  /* A chosen color replaces the sage, with light text to suit any of them. */
  .sb.tinted {
    --ink: #fff;
    --soft: rgba(255, 255, 255, 0.72);
    background: linear-gradient(160deg, var(--tint-light), var(--tint-deep));
  }
  .grid {
    height: 88%;
    aspect-ratio: 1;
    max-width: 92%;
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-rows: 1fr 1fr;
    gap: 4cqh;
  }
  .cell {
    min-width: 0;
    min-height: 0;
    display: flex;
    flex-direction: column;
    justify-content: center;
  }
  .label {
    font-size: max(4.4cqh, 1rem);
    font-weight: 600;
    color: var(--soft);
  }
  .label b {
    color: var(--ink);
    font-weight: 700;
  }
  .day {
    font-family: var(--font-rounded);
    font-size: 26cqh;
    line-height: 0.95;
    font-weight: 500;
  }
  svg {
    height: 100%;
    width: 100%;
  }
  .value {
    font-size: max(6.4cqh, 1.2rem);
    font-weight: 700;
    line-height: 1.1;
  }
  .big {
    font-family: var(--font-rounded);
    font-size: 17cqh;
    line-height: 1;
    font-weight: 500;
    white-space: nowrap;
  }
  .big.small {
    font-size: 11cqh;
  }
</style>
