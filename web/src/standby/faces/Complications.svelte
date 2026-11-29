<script lang="ts">
  // A watch face built around small widgets. As a dial, the hands sit in the middle with a
  // widget in each corner and one inside the dial; as a module board, the time is digital and
  // the widgets sit in panes round it. Every widget is a slot, chosen and arranged per face.
  import { timeText } from "../../lib/format";
  import SlotCell from "../SlotCell.svelte";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  const DEFAULTS = ["date", "weather", "solar-ring", "inside", "next"];
  let slots = $derived(DEFAULTS.map((fallback, i) => context.slots?.[i] ?? fallback));
  let board = $derived(o.layout === "modules");
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);
  const sixty = Array.from({ length: 60 }, (_, i) => i);
  const twelve = Array.from({ length: 12 }, (_, i) => i);
  const at = (hour: number, radius: number) => ({ x: Math.sin((hour * Math.PI) / 6) * radius, y: -Math.cos((hour * Math.PI) / 6) * radius });
</script>

<div class="sb" class:tinted={o.ground === "color"} data-part="Layout">
  {#if board}
    <div class="board">
      <div class="pane p0"><SlotCell index={0} kind={slots[0]!} {now} {context} /></div>
      <div class="pane clock" data-part="Dial">
        <span class="time">{timeText(now)}</span>
        <span class="day">{now.toLocaleDateString(undefined, { weekday: "long" })}</span>
      </div>
      <div class="pane wide"><SlotCell index={4} kind={slots[4]!} {now} {context} /></div>
      <div class="pane p1"><SlotCell index={1} kind={slots[1]!} {now} {context} /></div>
      <div class="pane p2"><SlotCell index={2} kind={slots[2]!} {now} {context} /></div>
      <div class="pane p3"><SlotCell index={3} kind={slots[3]!} {now} {context} /></div>
    </div>
  {:else}
    <div class="stage">
      <div class="corner tl"><SlotCell index={0} kind={slots[0]!} {now} {context} /></div>
      <div class="corner tr"><SlotCell index={1} kind={slots[1]!} {now} {context} /></div>
      <div class="corner bl"><SlotCell index={2} kind={slots[2]!} {now} {context} /></div>
      <div class="corner br"><SlotCell index={3} kind={slots[3]!} {now} {context} /></div>
      <div class="inner"><SlotCell index={4} kind={slots[4]!} {now} {context} /></div>
      <svg class="dial" viewBox="-100 -100 200 200" data-part="Dial" role="img" aria-label="Analog clock">
        <circle r="99" class="plate" />
        {#if o.dial !== "clean"}
          {#each sixty as i (i)}
            <line y1="-97" y2={i % 5 === 0 ? -87 : -92} class="tick" class:major={i % 5 === 0} transform="rotate({i * 6})" />
          {/each}
        {/if}
        {#if o.dial === "numerals"}
          <g class="numerals" text-anchor="middle" dominant-baseline="central">
            {#each twelve as i (i)}{@const p = at(i, 75)}<text x={p.x} y={p.y}>{i || 12}</text>{/each}
          </g>
        {/if}
        <g class="hands">
          <line y1="0" y2="-12" class="stem" transform="rotate({hours * 30})" />
          <line y1="-12" y2="-52" class="hand" transform="rotate({hours * 30})" />
          <line y1="0" y2="-12" class="stem" transform="rotate({minutes * 6})" />
          <line y1="-12" y2="-86" class="hand" transform="rotate({minutes * 6})" />
          <line y1="18" y2="-92" class="second" transform="rotate({now.getSeconds() * 6})" />
          <circle r="3.4" class="pin" />
          <circle r="1.3" fill="#000" />
        </g>
      </svg>
    </div>
  {/if}
</div>

<style>
  .sb {
    --ink: #fff;
    --soft: rgba(255, 255, 255, 0.68);
    --accent: #ff9f0a;
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: #000;
    color: #fff;
  }
  /* With a color chosen, it becomes the accent; "Color" also puts it behind everything. */
  .sb {
    --accent: var(--tint-light);
  }
  .sb.tinted {
    background: radial-gradient(120% 100% at 50% 30%, var(--tint-deep), color-mix(in srgb, var(--tint-deep) 30%, #000) 85%);
  }

  /* ---- the dial ---- */
  .stage {
    position: relative;
    height: 94cqmin;
    width: 94cqmin;
  }
  .dial {
    position: absolute;
    inset: 11%;
    width: 78%;
    height: 78%;
    pointer-events: none;
  }
  .plate {
    fill: rgba(255, 255, 255, 0.045);
    stroke: rgba(255, 255, 255, 0.12);
    stroke-width: 0.6;
  }
  .tick {
    stroke: rgba(255, 255, 255, 0.45);
    stroke-width: 0.9;
  }
  .tick.major {
    stroke: #fff;
    stroke-width: 2;
  }
  .numerals {
    font-family: var(--font-rounded);
    font-size: 13px;
    font-weight: 600;
    fill: #fff;
  }
  .stem {
    stroke: #fff;
    stroke-width: 2.4;
    stroke-linecap: round;
  }
  .hand {
    stroke: #fff;
    stroke-width: 6.5;
    stroke-linecap: round;
  }
  .second {
    stroke: var(--accent);
    stroke-width: 1.3;
  }
  .pin {
    fill: var(--accent);
  }
  /* A widget in each corner, on a round plate, and one inside the lower half of the dial. */
  .corner,
  .inner {
    position: absolute;
    box-sizing: border-box;
    border-radius: 50%;
    padding: 3.2%;
    background: rgba(255, 255, 255, 0.07);
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.12);
  }
  .corner {
    width: 25%;
    height: 25%;
  }
  .tl { left: 0; top: 0; }
  .tr { right: 0; top: 0; }
  .bl { left: 0; bottom: 0; }
  .br { right: 0; bottom: 0; }
  .inner {
    left: 37%;
    top: 60%;
    width: 26%;
    height: 22%;
    border-radius: 22%;
    background: none;
    box-shadow: none;
  }
  .corner :global(.cell),
  .inner :global(.cell) {
    align-items: center;
    text-align: center;
  }

  /* ---- the module board ---- */
  .board {
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 5cqh 4cqw;
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    grid-template-rows: 1.25fr 0.8fr 1fr;
    gap: 2.4cqh;
  }
  .pane {
    min-width: 0;
    min-height: 0;
    box-sizing: border-box;
    padding: 2.4cqh 2.6cqh;
    border-radius: 4cqh;
    background: rgba(255, 255, 255, 0.08);
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.1);
  }
  .pane.clock {
    grid-column: span 2;
    container-type: size;
    display: flex;
    flex-direction: column;
    justify-content: center;
    background: none;
    box-shadow: none;
    padding: 0 1cqw;
  }
  .pane.wide {
    grid-column: span 3;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(78cqh, 30cqw);
    line-height: 0.95;
    font-weight: 600;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
    color: var(--accent);
  }
  .day {
    font-size: 14cqh;
    font-weight: 600;
    color: var(--soft);
  }
  /* A tall screen: the time across the top, then the widgets two by two with the wide one between. */
  @container (orientation: portrait) {
    .board {
      grid-template-columns: repeat(2, minmax(0, 1fr));
      grid-template-rows: 0.9fr 1fr 0.8fr 1fr;
      grid-template-areas:
        "clock clock"
        "a b"
        "wide wide"
        "c d";
    }
    .pane.clock { grid-area: clock; }
    .pane.wide { grid-area: wide; }
    .pane.p0 { grid-area: a; }
    .pane.p1 { grid-area: b; }
    .pane.p2 { grid-area: c; }
    .pane.p3 { grid-area: d; }
  }
</style>
