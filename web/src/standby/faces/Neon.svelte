<script lang="ts">
  // The time as a tube of light in the face's color, glowing against the dark.
  import { timeText } from "../../lib/format";
  import Strokes from "../../lib/Strokes.svelte";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
</script>

<div class="sb">
  <div class="time"><Strokes text={timeText(now)} height={120} /></div>
  <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 6cqh;
    background: radial-gradient(circle at 50% 46%, color-mix(in srgb, var(--tint-deep) 38%, #05050a), #05050a 72%);
  }
  .time {
    width: 70cqw;
    height: 46cqh;
    --stroke: 2.4cqh;
    color: color-mix(in srgb, var(--tint-light) 35%, white);
    filter: drop-shadow(0 0 1.2cqh var(--tint-light)) drop-shadow(0 0 5cqh var(--tint-light));
  }
  .date {
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    letter-spacing: 0.04em;
    color: color-mix(in srgb, var(--tint-light) 70%, white);
  }
</style>
