<script lang="ts">
  // A clock that wanders slowly around a black screen, so no pixel stays lit for long.
  import { timeText } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
</script>

<div class="sb">
  <div class="drift-x">
    <div class="drift-y">
      <div class="time">{timeText(now)}</div>
      <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
    </div>
  </div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    background: #000;
    overflow: hidden;
  }
  /* Two different periods on each axis, so the clock wanders instead of bouncing on a line. */
  .drift-x {
    width: 56cqw;
    animation: x 97s ease-in-out infinite alternate;
    animation-delay: -30s;
  }
  .drift-y {
    animation: y 61s ease-in-out infinite alternate;
    animation-delay: -20s;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(34cqh, 19cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    color: color-mix(in srgb, var(--tint-light) 70%, white);
    font-variant-numeric: tabular-nums;
  }
  .date {
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    color: rgba(255, 255, 255, 0.75);
    padding-left: 0.6cqw;
  }
  @keyframes x {
    from {
      transform: translateX(3cqw);
    }
    to {
      transform: translateX(41cqw);
    }
  }
  @keyframes y {
    from {
      transform: translateY(4cqh);
    }
    to {
      transform: translateY(54cqh);
    }
  }
</style>
