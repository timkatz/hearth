<script lang="ts">
  // Three rings filling as the hour, minute and second pass, with the time at their center.
  import { timeText } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  let twelve = $derived(o.hours !== "24-hour");
  let clockText = $derived(twelve ? timeText(now) : `${String(now.getHours()).padStart(2, "0")}:${String(now.getMinutes()).padStart(2, "0")}`);
  let palette = $derived(o.colors === "color" ? ["var(--tint-light)", "color-mix(in srgb, var(--tint-light) 60%, #fff)", "#ffffff"] : o.colors === "mono" ? ["#ffffff", "#b9bcc4", "#7d818b"] : ["#fa114f", "#92e82a", "#1eeaef"]);
  let rings = $derived([
    { r: 88, name: "Hours", color: palette[0]!, part: ((now.getHours() % 12) + now.getMinutes() / 60) / 12 },
    { r: 70, name: "Minutes", color: palette[1]!, part: (now.getMinutes() + now.getSeconds() / 60) / 60 },
    { r: 52, name: "Seconds", color: palette[2]!, part: now.getSeconds() / 60 },
  ]);
</script>

<div class="sb" data-part="Rings">
  <div class="dial">
    <svg viewBox="-100 -100 200 200" aria-hidden="true">
      {#each rings as ring (ring.r)}
        {@const length = 2 * Math.PI * ring.r}
        <circle r={ring.r} fill="none" style="stroke: {ring.color}" stroke-opacity="0.22" stroke-width="15" />
        <circle
          r={ring.r}
          fill="none"
          style="stroke: {ring.color}"
          stroke-width="15"
          stroke-linecap="round"
          stroke-dasharray="{Math.max(0.01, ring.part) * length} {length}"
          transform="rotate(-90)"
        />
      {/each}
    </svg>
    <div class="center">
      <span class="time">{clockText}{#if twelve}<small>{now.getHours() < 12 ? "AM" : "PM"}</small>{/if}</span>
      <span class="date">{now.toLocaleDateString(undefined, { weekday: "short", day: "numeric" })}</span>
    </div>
  </div>
  {#if o.key !== "hidden"}
    <!-- which ring is which: each fills clockwise from the top as its hour, minute or second passes -->
    <ul class="key" data-part="Key">
      {#each rings as ring (ring.r)}<li><i style="background: {ring.color}"></i>{ring.name}</li>{/each}
    </ul>
  {/if}
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 2.5cqh;
    background: #000;
  }
  .key {
    list-style: none;
    margin: 0;
    padding: 0;
    display: flex;
    gap: 4cqmin;
    font-size: max(3cqh, 0.85rem);
    font-weight: 600;
    color: rgba(255, 255, 255, 0.75);
  }
  .key li {
    display: flex;
    align-items: center;
    gap: 1.2cqmin;
  }
  .key i {
    width: 2.2cqmin;
    height: 2.2cqmin;
    border-radius: 50%;
  }
  .time small {
    margin-left: 0.25em;
    font-size: 0.32em;
    font-weight: 700;
    letter-spacing: 0;
    color: rgba(255, 255, 255, 0.7);
  }
  .dial {
    position: relative;
    height: 84%;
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
