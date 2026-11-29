<script lang="ts">
  // Numerals drawn as single tall strokes that run the full height of the screen.
  // A photo will sit behind them once albums are connected.
  import { timeParts } from "../../lib/format";
  import { STROKES } from "../../lib/Strokes.svelte";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let t = $derived(timeParts(now));
  let digits = $derived((t.hour.padStart(2, "0") + t.minute).split(""));

  // Hours on the left, minutes on the right, with open space between for the subject of a photo.
  const X = [14, 88, 208, 282];
</script>

<div class="sb wp-plain">
  <svg viewBox="0 0 356 200" preserveAspectRatio="xMidYMid meet" role="img" aria-label="{t.hour}:{t.minute}">
    {#each digits as digit, i (i)}
      <path d={STROKES[digit]} transform="translate({X[i]} 0)" />
    {/each}
  </svg>
  <span class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</span>
</div>

<style>
  .sb {
    position: relative;
    width: 100%;
    height: 100%;
  }
  svg {
    position: absolute;
    inset: 3cqh 2cqw;
    width: calc(100% - 4cqw);
    height: calc(100% - 6cqh);
  }
  path {
    fill: none;
    stroke: rgba(255, 255, 255, 0.55);
    stroke-width: 11;
    stroke-linecap: round;
    stroke-linejoin: round;
  }
  .date {
    position: absolute;
    left: 0;
    right: 0;
    top: 50%;
    transform: translateY(-50%);
    text-align: center;
    font-size: max(3.6cqh, 0.9rem);
    font-weight: 700;
    line-height: 1.3;
    padding: 0 38cqw;
  }
</style>
