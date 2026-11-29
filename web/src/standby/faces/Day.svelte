<script lang="ts">
  // The day, written large: weekday in outline capitals over one enormous date.
  import { timeText } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
</script>

<div class="sb">
  <div class="weekday">{now.toLocaleDateString(undefined, { weekday: "long" })}</div>
  <div class="date">{now.getDate()}</div>
  <div class="time">{timeText(now)}</div>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    background: #1f1f22;
  }
  .weekday {
    font-size: max(8cqh, 1.2rem);
    font-weight: 700;
    letter-spacing: 0.16em;
    text-transform: uppercase;
    color: #ff9f0a;
  }
  .date {
    font-family: var(--font-rounded);
    font-size: min(60cqh, 60cqw);
    line-height: 0.92;
    font-weight: 800;
    color: #f2f2f4;
  }
  .time {
    font-size: max(6cqh, 1.1rem);
    font-weight: 700;
    color: #f2f2f4;
  }
</style>
