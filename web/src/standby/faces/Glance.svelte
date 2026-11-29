<script lang="ts">
  // The time on one side; four things worth knowing on the other, as glass tiles.
  import { timeParts } from "../../lib/format";
  import SlotCell from "../SlotCell.svelte";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  const DEFAULTS = ["weather", "next", "inside", "solar"];
  let slots = $derived(DEFAULTS.map((fallback, i) => context.slots?.[i] ?? fallback));
  let t = $derived(timeParts(now));
</script>

<div class="sb wp-folds">
  <div class="left" data-part="Clock">
    <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
    <div class="time">{t.hour}:{t.minute}</div>
  </div>
  <div class="tiles" data-part="Widgets">
    {#each slots as slot, i (i)}
      <div class="tile"><SlotCell index={i} kind={slot} {now} {context} /></div>
    {/each}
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
    --ink: #fff;
    --soft: rgba(255, 255, 255, 0.78);
    padding: 2.4cqh;
    border-radius: 5cqh;
    backdrop-filter: none;
    -webkit-backdrop-filter: none;
    align-items: stretch;
    text-align: left;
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
