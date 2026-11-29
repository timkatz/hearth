<script lang="ts">
  // For a dark room: the time as a thin red line and nothing else.
  import { timeText } from "../../lib/format";
  import Strokes from "../../lib/Strokes.svelte";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
</script>

<div class="sb"><div class="time"><Strokes text={timeText(now)} height={120} /></div></div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #000;
    color: #a3140d;
  }
  .time {
    width: 62cqw;
    height: 42cqh;
    --stroke: 1.6cqh;
  }
</style>
