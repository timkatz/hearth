<script lang="ts">
  // Four small widgets on a calm color: the date, a dial, what is playing, and the weather.
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const ticks = Array.from({ length: 60 }, (_, i) => i);
</script>

<div class="sb">
  <div class="grid">
    <div class="cell date">
      <span><b>{now.toLocaleDateString(undefined, { weekday: "short" })}</b> {now.toLocaleDateString(undefined, { month: "short" })}</span>
      <span class="day">{now.getDate()}</span>
    </div>
    <div class="cell">
      <svg viewBox="-100 -100 200 200" aria-hidden="true">
        <circle r="96" fill="#f4f6f5" />
        {#each ticks as i (i)}
          <line y1="-90" y2={i % 5 === 0 ? -76 : -84} stroke="#1d2a26" stroke-width={i % 5 === 0 ? 2.6 : 1} transform="rotate({i * 6})" />
        {/each}
        <line y1="10" y2="-48" stroke="#1d2a26" stroke-width="6" stroke-linecap="round" transform="rotate({hours * 30})" />
        <line y1="10" y2="-78" stroke="#1d2a26" stroke-width="4" stroke-linecap="round" transform="rotate({minutes * 6})" />
        <line y1="18" y2="-84" stroke="#ff9f0a" stroke-width="1.6" transform="rotate({now.getSeconds() * 6})" />
        <circle r="4" fill="#ff9f0a" />
      </svg>
    </div>
    <div class="cell">
      <span class="label">{s.playing ? "Playing" : "Music"}</span>
      <span class="value">{s.playing ?? "Not playing"}</span>
    </div>
    <div class="cell">
      {#if s.temperature}
        <span class="temp">{s.temperature}</span>
        <span class="label">{s.condition}</span>
      {:else if s.inside}
        <span class="temp">{s.inside}</span>
        <span class="label">Inside</span>
      {:else}
        <span class="label">No weather</span>
      {/if}
    </div>
  </div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #a7bcb4;
    color: #1d2a26;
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
  .date span:first-child {
    font-size: max(5.5cqh, 1rem);
    font-weight: 500;
    color: #4c625b;
  }
  .date b {
    color: #1d2a26;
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
  .label {
    font-size: max(4.4cqh, 1rem);
    font-weight: 600;
    color: #4c625b;
  }
  .value {
    font-size: max(6.4cqh, 1.2rem);
    font-weight: 700;
    line-height: 1.1;
  }
  .temp {
    font-family: var(--font-rounded);
    font-size: 17cqh;
    line-height: 1;
    font-weight: 500;
  }
</style>
