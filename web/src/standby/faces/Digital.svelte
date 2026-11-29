<script lang="ts">
  import { dateText, timeText } from "../../lib/format";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
</script>

<div class="sb">
  <div class="corners">
    <div>
      {#if s.temperature}
        <div class="big">{s.temperature}</div>
        <div class="small">{s.condition}</div>
      {/if}
    </div>
    <div class="right">
      {#if s.next}
        <div class="small">Next · {s.next.time}</div>
        <div class="mid">{s.next.title}</div>
      {/if}
    </div>
  </div>
  <div class="center">
    <div class="time">{timeText(now)}</div>
    <div class="date">{dateText(now)}</div>
  </div>
  <div class="slots">
    {#if s.inside}<div class="slot"><span>Inside</span><b>{s.inside}</b></div>{/if}
    {#if s.doors}<div class="slot" class:warn={s.doorsOpen}><span>Doors</span><b>{s.doors}</b></div>{/if}
    {#if s.playing}<div class="slot"><span>Playing</span><b>{s.playing}</b></div>{/if}
    {#if s.solar}<div class="slot"><span>Solar</span><b>{s.solar}</b></div>{/if}
  </div>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 6cqh 4cqw;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    background: radial-gradient(circle at 50% 40%, color-mix(in srgb, var(--tint-deep) 55%, black), #05060d 80%);
  }
  .corners {
    display: flex;
    justify-content: space-between;
    min-height: 9cqh;
  }
  .right {
    text-align: right;
  }
  .big {
    font-size: 7cqh;
    font-weight: 600;
  }
  .mid {
    font-size: max(4.4cqh, 1rem);
    font-weight: 700;
  }
  .small {
    font-size: max(3.2cqh, 0.9rem);
    font-weight: 600;
    color: var(--ink-2);
  }
  .center {
    text-align: center;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(26cqw, 45cqh);
    line-height: 0.9;
    font-weight: 700;
    letter-spacing: -0.035em;
    background: linear-gradient(180deg, #ffffff 30%, color-mix(in srgb, var(--tint-light) 60%, white) 100%);
    -webkit-background-clip: text;
    background-clip: text;
    color: transparent;
    font-variant-numeric: tabular-nums;
  }
  .date {
    font-weight: 600;
    margin-top: 1.5cqh;
    font-size: max(4.2cqh, 1rem);
    color: var(--ink-2);
  }
  .slots {
    display: flex;
    gap: 1.1cqw;
    min-height: 9cqh;
  }
  .slot {
    flex: 1;
    padding: 1.8cqh 1.5cqw;
    border-radius: 2.6cqh;
    background: var(--glass);
    box-shadow: var(--glass-rim);
    display: flex;
    flex-direction: column;
    gap: 0.3cqh;
    font-size: max(2.8cqh, 0.85rem);
    font-weight: 600;
    color: var(--ink-2);
  }
  .slot b {
    font-size: max(4cqh, 1rem);
    font-weight: 600;
    color: var(--ink);
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .slot.warn {
    background: rgba(255, 159, 10, 0.22);
  }
  @container (orientation: portrait) {
    .big {
      font-size: 9cqw;
    }
    .mid {
      font-size: 5cqw;
    }
    .date {
      font-size: min(3.6cqh, 5.4cqw);
    }
    .slots {
      flex-wrap: wrap;
      gap: 2cqw;
    }
    .slot {
      flex: 1 1 40%;
      padding: 1.6cqh 4cqw;
    }
  }
</style>
