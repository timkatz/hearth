<script lang="ts">
  // The month on a white page, today circled, with the time and the next event beside it.
  import { timeText } from "../../lib/format";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
  let today = $derived(now.getDate());
  let cells = $derived.by(() => {
    const first = new Date(now.getFullYear(), now.getMonth(), 1).getDay();
    const days = new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate();
    return [...Array<null>(first).fill(null), ...Array.from({ length: days }, (_, i) => i + 1)];
  });
  const letters = ["S", "M", "T", "W", "T", "F", "S"];
</script>

<div class="sb">
  <div class="month">
    <h2>{now.toLocaleDateString(undefined, { month: "long", year: "numeric" })}</h2>
    <div class="grid">
      {#each letters as letter, i (i)}<span class="head">{letter}</span>{/each}
      {#each cells as day, i (i)}
        <span class:today={day === today} class:weekend={i % 7 === 0 || i % 7 === 6}>{day ?? ""}</span>
      {/each}
    </div>
  </div>
  <div class="side">
    <div class="time">{timeText(now)}</div>
    <div class="weekday">{now.toLocaleDateString(undefined, { weekday: "long" })}</div>
    {#if s.next}
      <div class="next"><span>Next · {s.next.time}</span><b>{s.next.title}</b></div>
    {/if}
  </div>
</div>

<style>
  .sb {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 7cqh 6cqw;
    display: flex;
    align-items: center;
    gap: 6cqw;
    background: #f5f3ef;
    color: #1c1c1e;
  }
  .month {
    height: 100%;
    aspect-ratio: 1.05;
    display: flex;
    flex-direction: column;
    gap: 3cqh;
  }
  h2 {
    margin: 0;
    font-size: max(6cqh, 1.1rem);
    font-weight: 700;
    color: #e0362c;
  }
  .grid {
    flex: 1;
    display: grid;
    grid-template-columns: repeat(7, 1fr);
    grid-auto-rows: 1fr;
    place-items: center;
    font-size: max(4.6cqh, 0.9rem);
    font-weight: 500;
    color: #3a66c4;
  }
  .grid span {
    display: flex;
    align-items: center;
    justify-content: center;
    height: 88%;
    aspect-ratio: 1;
    border-radius: 50%;
  }
  .head {
    font-weight: 700;
    color: #1c1c1e;
  }
  .weekend {
    color: #9aa0ab;
  }
  .today {
    background: #e0362c;
    color: #fff;
    font-weight: 700;
  }
  .side {
    flex: 1;
    min-width: 0;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(22cqh, 11cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
  }
  .weekday {
    font-size: max(5cqh, 1rem);
    font-weight: 600;
    color: #6b6f78;
  }
  .next {
    margin-top: 6cqh;
    display: flex;
    flex-direction: column;
    font-size: max(3.2cqh, 0.8rem);
    color: #6b6f78;
  }
  .next b {
    font-size: max(5cqh, 1rem);
    color: #1c1c1e;
  }
  @container (orientation: portrait) {
    .sb {
      flex-direction: column-reverse;
      align-items: stretch;
    }
    .sb {
      gap: 3cqh;
    }
    .month {
      flex: 1;
      min-height: 0;
      height: auto;
      width: 100%;
      aspect-ratio: auto;
    }
    .side {
      flex: none;
      display: flex;
      align-items: baseline;
      flex-wrap: wrap;
      gap: 0 4cqw;
    }
    .time {
      font-size: 20cqw;
    }
    .next {
      margin-top: 0;
      width: 100%;
    }
  }
</style>
