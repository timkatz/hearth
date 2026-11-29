<script lang="ts">
  // A digital sports watch: a thick case, a liquid-crystal display in rows, and the
  // home's readings where a watch would keep its stopwatch and alarms.
  import SevenSeg from "../SevenSeg.svelte";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  let s = $derived(summary({ ...context, hide: [] }));
  const two = (n: number) => String(n).padStart(2, "0");
  let twelve = $derived(o.hours !== "24-hour");
  let hours = $derived(twelve ? now.getHours() % 12 || 12 : now.getHours());
  let time = $derived(`${twelve ? String(hours).padStart(2, " ") : two(hours)}:${two(now.getMinutes())}`);
  let day = $derived(now.toLocaleDateString(undefined, { weekday: "short" }).toUpperCase().slice(0, 3));
  let date = $derived(`${two(now.getMonth() + 1)}-${two(now.getDate())}`);
  // Ten blocks that fill through the minute, the way a watch counts its seconds round the edge.
  let blocks = $derived(Math.floor(now.getSeconds() / 6));
  let digits = (text: string | undefined) => (text ?? "--").replace(/[^0-9-]/g, "").slice(0, 3) || "--";
  let solarBars = $derived(Math.max(0, Math.min(5, Math.round(((s.solarValue ?? 0) / 6) * 5))));
</script>

<div class="sb case-{o.case ?? 'black'}" data-part="Case">
  <i class="strap"></i>
  <div class="watch shape-{o.shape ?? 'square'}">
    <i class="btn b1"></i><i class="btn b2"></i><i class="btn b3"></i><i class="btn b4"></i>
    <span class="word top">HEARTH</span>
    <span class="word l1">LIGHT</span>
    <span class="word r1">MODE</span>
    <span class="word l2">HOME</span>
    <span class="word r2">SCENE</span>
    <i class="screw s1"></i><i class="screw s2"></i><i class="screw s3"></i><i class="screw s4"></i>
    <div class="glass lcd-{o.display ?? 'positive'}" data-part="Display">
      <div class="row head">
        <span class="box">{day}</span>
        <span class="seg small"><SevenSeg text={date} /></span>
        <span class="meter" aria-hidden="true">{#each Array(10) as _, i (i)}<b class:on={i <= blocks}></b>{/each}</span>
      </div>
      <div class="row main">
        {#if twelve}<span class="ampm">{now.getHours() < 12 ? "AM" : "PM"}</span>{/if}
        <span class="seg big"><SevenSeg text={time} /></span>
        <span class="seg secs"><SevenSeg text={two(now.getSeconds())} /></span>
      </div>
      <div class="row foot">
        <span class="cell"><em>OUT</em><span class="seg small"><SevenSeg text={digits(s.temperature)} /></span></span>
        <span class="cell"><em>IN</em><span class="seg small"><SevenSeg text={digits(s.inside)} /></span></span>
        <span class="cell"><em>SOLAR</em><span class="bars">{#each Array(5) as _, i (i)}<b class:on={i < solarBars}></b>{/each}</span></span>
        <span class="cell"><em>DOORS</em><span class="flag" class:alert={s.doorsOpen}>{s.doors ? (s.doorsOpen ? "OPEN" : "LOCK") : "--"}</span></span>
      </div>
    </div>
  </div>
</div>

<style>
  .sb {
    position: relative;
    overflow: hidden;
    --case: #17181b;
    --case-2: #2a2c31;
    --mark: #d8dade;
    --accent: #e23b3b;
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: radial-gradient(120% 100% at 50% 30%, #2b2d33 0%, #0a0a0c 80%);
    font-family: "JetBrains Mono Variable", ui-monospace, Menlo, monospace;
  }
  .case-color {
    --case: color-mix(in srgb, var(--tint-deep) 80%, #000);
    --case-2: var(--tint-light);
    --accent: #fff;
    background: radial-gradient(120% 100% at 50% 30%, color-mix(in srgb, var(--tint-deep) 55%, #000) 0%, #07070a 80%);
  }
  .case-olive {
    --case: #3d4630;
    --case-2: #59653f;
    --accent: #e0a23a;
  }
  .case-white {
    --case: #e9eaec;
    --case-2: #c9cbd0;
    --mark: #2b2d33;
    --accent: #1f6fe0;
    background: radial-gradient(120% 100% at 50% 30%, #f3f4f6 0%, #b9bcc3 90%);
  }
  .case-red {
    --case: #a51f24;
    --case-2: #d5383d;
    --accent: #ffd60a;
  }
  /* The strap runs behind the case and off the top and bottom of the screen. */
  .strap {
    position: absolute;
    top: 0;
    bottom: 0;
    left: 50%;
    width: 62cqmin;
    transform: translateX(-50%);
    background:
      repeating-linear-gradient(180deg, rgba(0, 0, 0, 0.28) 0 0.5cqmin, rgba(0, 0, 0, 0) 0.5cqmin 5cqmin),
      linear-gradient(90deg, rgba(0, 0, 0, 0.45), rgba(255, 255, 255, 0.07) 22%, rgba(255, 255, 255, 0.03) 78%, rgba(0, 0, 0, 0.5)),
      var(--case);
  }
  /* The case: a rounded block, lit from above, with a raised bezel round the glass. */
  .watch {
    position: relative;
    height: 84cqmin;
    width: 96cqmin;
    max-width: 92cqw;
    box-sizing: border-box;
    padding: 11cqmin 12cqmin;
    border-radius: 15cqmin;
    background:
      linear-gradient(180deg, rgba(255, 255, 255, 0.2) 0%, rgba(255, 255, 255, 0) 14%, rgba(0, 0, 0, 0.3) 100%),
      linear-gradient(135deg, var(--case-2), var(--case) 60%);
    box-shadow:
      inset 0 0 0 0.5cqmin rgba(255, 255, 255, 0.1),
      inset 0 -2cqmin 3cqmin rgba(0, 0, 0, 0.5),
      inset 0 0 0 7cqmin rgba(0, 0, 0, 0.14),
      0 4cqmin 8cqmin rgba(0, 0, 0, 0.6);
  }
  .watch.shape-round {
    width: 86cqmin;
    height: 86cqmin;
    border-radius: 50%;
    padding: 17cqmin 15cqmin;
  }
  /* The four buttons, two a side. */
  .btn {
    position: absolute;
    width: 3.2cqmin;
    height: 12cqmin;
    border-radius: 1.2cqmin;
    background: linear-gradient(90deg, var(--case), var(--case-2) 50%, var(--case));
    box-shadow: inset 0 0 0 0.3cqmin rgba(0, 0, 0, 0.35);
  }
  .b1, .b3 { left: -2.4cqmin; }
  .b2, .b4 { right: -2.4cqmin; }
  .b1, .b2 { top: 20cqmin; }
  .b3, .b4 { bottom: 20cqmin; }
  .word {
    position: absolute;
    font-size: 2.6cqmin;
    font-weight: 800;
    letter-spacing: 0.18em;
    color: var(--mark);
    opacity: 0.85;
  }
  .word.top {
    top: 4.2cqmin;
    left: 0;
    right: 0;
    text-align: center;
    font-size: 3.4cqmin;
    color: var(--accent);
    opacity: 1;
  }
  .word.l1, .word.l2 { left: 3.4cqmin; writing-mode: vertical-rl; transform: rotate(180deg); }
  .word.r1, .word.r2 { right: 3.4cqmin; writing-mode: vertical-rl; }
  .word.l1, .word.r1 { top: 21cqmin; }
  .word.l2, .word.r2 { bottom: 21cqmin; }
  .shape-round .word:not(.top) { display: none; }
  .shape-round .word.top { top: 7cqmin; }
  .screw {
    position: absolute;
    width: 3cqmin;
    height: 3cqmin;
    border-radius: 50%;
    background: radial-gradient(circle at 35% 30%, #c9ccd2, #5b5e66 70%);
    box-shadow: inset 0 0 0 0.3cqmin rgba(0, 0, 0, 0.4);
  }
  .s1 { left: 9cqmin; top: 6cqmin; }
  .s2 { right: 9cqmin; top: 6cqmin; }
  .s3 { left: 9cqmin; bottom: 6cqmin; }
  .s4 { right: 9cqmin; bottom: 6cqmin; }
  .shape-round .screw { display: none; }

  /* The glass: a recessed liquid-crystal panel. */
  .glass {
    --lcd: #b9c4a7;
    --ink: #1a2016;
    container-type: size;
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 5cqh 5cqw;
    border-radius: 3cqmin;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    gap: 3cqh;
    background: linear-gradient(160deg, color-mix(in srgb, var(--lcd) 92%, #fff), var(--lcd) 40%, color-mix(in srgb, var(--lcd) 86%, #000));
    color: var(--ink);
    box-shadow:
      inset 0 0.8cqmin 1.6cqmin rgba(0, 0, 0, 0.45),
      0 0 0 0.7cqmin #050506,
      0 0 0 1.1cqmin rgba(255, 255, 255, 0.14);
  }
  .lcd-negative { --lcd: #101216; --ink: #dfe6ea; }
  .lcd-amber { --lcd: #1a1206; --ink: #ffb23a; }
  .lcd-blue { --lcd: #071426; --ink: #6fd3ff; }
  .lcd-green { --lcd: #06140c; --ink: #58f08a; }
  .shape-round .glass {
    border-radius: 6cqmin;
  }
  .row {
    display: flex;
    align-items: center;
    gap: 3cqw;
    min-height: 0;
  }
  .head {
    height: 16cqh;
    justify-content: space-between;
  }
  .main {
    flex: 1;
    align-items: flex-end;
    justify-content: center;
    gap: 2cqw;
    border-top: 0.5cqh solid color-mix(in srgb, var(--ink) 55%, transparent);
    border-bottom: 0.5cqh solid color-mix(in srgb, var(--ink) 55%, transparent);
    padding: 3cqh 0;
  }
  .foot {
    height: 20cqh;
    justify-content: space-between;
    gap: 2cqw;
  }
  .seg {
    display: block;
    height: 100%;
  }
  .seg.big {
    flex: 1;
    min-width: 0;
    height: 100%;
    display: flex;
    justify-content: flex-end;
  }
  .seg.secs {
    flex: none;
    width: 15cqw;
    height: 46%;
  }
  .seg.small {
    height: 11cqh;
  }
  .box {
    padding: 0.5cqh 2cqw;
    border: 0.6cqh solid currentColor;
    border-radius: 1cqmin;
    font-size: 8cqh;
    font-weight: 800;
    letter-spacing: 0.08em;
    line-height: 1.1;
  }
  .ampm {
    align-self: flex-start;
    font-size: 6cqh;
    font-weight: 800;
  }
  .meter,
  .bars {
    display: flex;
    gap: 0.7cqw;
    align-items: flex-end;
    height: 9cqh;
  }
  .meter b,
  .bars b {
    width: 1.6cqw;
    height: 100%;
    background: currentColor;
    opacity: 0.1;
  }
  .bars b:nth-child(1) { height: 36%; }
  .bars b:nth-child(2) { height: 52%; }
  .bars b:nth-child(3) { height: 68%; }
  .bars b:nth-child(4) { height: 84%; }
  .meter b.on,
  .bars b.on {
    opacity: 1;
  }
  .cell {
    display: flex;
    flex-direction: column;
    align-items: flex-start;
    gap: 1cqh;
    min-width: 0;
  }
  em {
    font-style: normal;
    font-size: 4.6cqh;
    font-weight: 800;
    letter-spacing: 0.1em;
    opacity: 0.75;
  }
  .flag {
    font-size: 8cqh;
    font-weight: 800;
    letter-spacing: 0.06em;
    line-height: 1.3;
  }
  .flag.alert {
    background: currentColor;
    padding: 0 1.2cqw;
  }
  .flag.alert::first-line {
    color: var(--lcd);
  }
</style>
