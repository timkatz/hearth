<script lang="ts">
  // Two-tone numerals: a soft wide stroke with a bright line running through it, on the wallpaper color.
  import { timeParts } from "../../lib/format";
  import Strokes from "../../lib/Strokes.svelte";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let t = $derived(timeParts(now));
</script>

<div class="sb wp-mesh">
  <div class="time"><Strokes text="{t.hour}:{t.minute}" height={130} variant="duo" /></div>
  <div class="foot">
    <span>{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
    <span>{now.toLocaleDateString(undefined, { month: "long", day: "numeric" })}</span>
  </div>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 6cqh 6cqw;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
  }
  .time {
    flex: 1;
    min-height: 0;
    padding: 4cqh 4cqw;
    --stroke: 7cqh;
  }
  .foot {
    display: flex;
    justify-content: space-between;
    font-size: max(4.4cqh, 1rem);
    font-weight: 700;
  }
</style>
