<script lang="ts">
  import { dateText, timeText } from "../../lib/format";
  import Strokes from "../../lib/Strokes.svelte";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
</script>

<div class="sb">
  <i class="a"></i>
  <i class="b"></i>
  <i class="c"></i>
  <div class="center">
    <div class="time"><Strokes text={timeText(now)} height={120} /></div>
    <div class="date">{dateText(now)}</div>
  </div>
</div>

<style>
  .sb {
    position: relative;
    width: 100%;
    height: 100%;
    overflow: hidden;
    background: #060814;
  }
  i {
    position: absolute;
    width: 70cqw;
    height: 70cqw;
    border-radius: 50%;
    opacity: 0.75;
    will-change: transform;
  }
  .a {
    left: -20cqw;
    top: -30cqw;
    background: radial-gradient(closest-side, #3fd0c0, rgba(63, 208, 192, 0));
    animation: move-a 47s ease-in-out infinite alternate;
  }
  .b {
    right: -25cqw;
    top: -10cqw;
    background: radial-gradient(closest-side, #7a5cf0, rgba(122, 92, 240, 0));
    animation: move-b 59s ease-in-out infinite alternate;
  }
  .c {
    left: 15cqw;
    bottom: -45cqw;
    background: radial-gradient(closest-side, #e0568f, rgba(224, 86, 143, 0));
    animation: move-a 71s ease-in-out infinite alternate-reverse;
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
    width: 60cqw;
    height: 40cqh;
    --stroke: 1.5cqh;
  }
  .date {
    margin-top: 5cqh;
    font-size: max(4cqh, 1rem);
    font-weight: 600;
  }
  @keyframes move-a {
    to {
      transform: translate(30cqw, 18cqw) scale(1.25);
    }
  }
  @keyframes move-b {
    to {
      transform: translate(-34cqw, 12cqw) scale(0.85);
    }
  }
</style>
