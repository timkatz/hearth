<script lang="ts">
  // Three rings filling as the hour, minute and second pass, with the time at their center.
  import { timeText } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let rings = $derived([
    { r: 88, color: "#fa114f", part: ((now.getHours() % 12) + now.getMinutes() / 60) / 12 },
    { r: 70, color: "#92e82a", part: (now.getMinutes() + now.getSeconds() / 60) / 60 },
    { r: 52, color: "#1eeaef", part: now.getSeconds() / 60 },
  ]);
</script>

<div class="sb">
  <div class="dial">
    <svg viewBox="-100 -100 200 200" aria-hidden="true">
      {#each rings as ring (ring.r)}
        {@const length = 2 * Math.PI * ring.r}
        <circle r={ring.r} fill="none" stroke={ring.color} stroke-opacity="0.22" stroke-width="15" />
        <circle
          r={ring.r}
          fill="none"
          stroke={ring.color}
          stroke-width="15"
          stroke-linecap="round"
          stroke-dasharray="{Math.max(0.01, ring.part) * length} {length}"
          transform="rotate(-90)"
        />
      {/each}
    </svg>
    <div class="center">
      <span class="time">{timeText(now)}</span>
      <span class="date">{now.toLocaleDateString(undefined, { weekday: "short", day: "numeric" })}</span>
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
    background: #000;
  }
  .dial {
    position: relative;
    height: 92%;
    max-width: 94%;
    aspect-ratio: 1;
  }
  svg {
    width: 100%;
    height: 100%;
  }
  .center {
    position: absolute;
    inset: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(13cqh, 13cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .date {
    font-size: max(3.6cqh, 0.9rem);
    font-weight: 600;
    color: rgba(255, 255, 255, 0.7);
    text-transform: uppercase;
    letter-spacing: 0.06em;
  }
</style>
