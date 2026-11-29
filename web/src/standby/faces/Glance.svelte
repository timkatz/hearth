<script lang="ts">
  // The time on one side; four things worth knowing on the other, as glass tiles.
  import { timeParts } from "../../lib/format";
  import Icon from "../../lib/Icon.svelte";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
  let t = $derived(timeParts(now));
</script>

<div class="sb wp-folds">
  <div class="left">
    <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
    <div class="time">{t.hour}:{t.minute}</div>
  </div>
  <div class="tiles">
    {#if s.temperature}
      <div class="tile"><Icon name="sun" size="7cqh" /><b>{s.temperature}</b><span>{s.condition}</span></div>
    {/if}
    {#if s.next}
      <div class="tile"><Icon name="calendar" size="7cqh" /><b>{s.next.title}</b><span>{s.next.time}</span></div>
    {/if}
    {#if s.inside}
      <div class="tile"><Icon name="garage" size="7cqh" /><b>{s.inside}</b><span>Inside</span></div>
    {/if}
    {#if s.solar}
      <div class="tile"><Icon name="sparkle" size="7cqh" /><b>{s.solar}</b><span>Solar</span></div>
    {:else if s.doors}
      <div class="tile" class:on={s.doorsOpen}><Icon name="lock" size="7cqh" /><b>{s.doors}</b><span>Doors</span></div>
    {/if}
  </div>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 5cqh 4cqw;
    display: flex;
    align-items: center;
    gap: 4cqw;
  }
  .left {
    flex: 1;
    min-width: 0;
  }
  .date {
    font-size: max(4.4cqh, 1rem);
    font-weight: 600;
    padding-left: 0.5cqw;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(30cqh, 16cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.04em;
    font-variant-numeric: tabular-nums;
  }
  .tiles {
    height: 100%;
    aspect-ratio: 1;
    max-width: 50%;
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-auto-rows: 1fr;
    gap: 2.4cqh;
  }
  .tile {
    padding: 1cqh;
    gap: 0.6cqh;
    border-radius: 5cqh;
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
  }
  .tile b {
    font-size: max(5.4cqh, 1.1rem);
    font-weight: 700;
    line-height: 1.1;
  }
  .tile span {
    font-size: max(4cqh, 1rem);
    opacity: 0.78;
  }
  @container (orientation: portrait) {
    .sb {
      flex-direction: column;
      align-items: stretch;
    }
    .left {
      flex: none;
    }
    .time {
      font-size: 30cqw;
    }
    .tiles {
      height: auto;
      flex: 1;
      aspect-ratio: auto;
      max-width: none;
    }
  }
</style>
