<script lang="ts">
  // The sky as the background: its color follows the conditions and the time of day.
  import { degrees, timeText } from "../../lib/format";
  import { home } from "../../lib/home.svelte";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
  let weather = $derived(home.live(context.weather));
  let night = $derived(home.get(context.sun)?.state === "below_horizon" || weather?.state === "clear-night");
  let sky = $derived.by(() => {
    const state = weather?.state ?? "";
    if (night) return "night";
    if (/rain|pour|lightning|hail/.test(state)) return "rain";
    if (/cloud|fog|wind/.test(state)) return "cloud";
    return "clear";
  });
  let humidity = $derived(weather?.attributes.humidity);
</script>

<div class="sb {sky}">
  <span class="orb"></span>
  <i class="c1"></i>
  <i class="c2"></i>
  <div class="top">
    <span class="place">{weather?.name ?? "Weather"}</span>
    <span class="time">{timeText(now)}</span>
  </div>
  <div class="temp">{s.temperature ?? s.inside ?? "--"}</div>
  <div class="row">
    <span><b>{s.condition || (weather ? "" : "No weather source")}</b></span>
    {#if typeof humidity === "number"}<span><b>{humidity}%</b> Humidity</span>{/if}
    {#if s.inside}<span><b>{s.inside}</b> Inside</span>{/if}
  </div>
  <svg class="hills" viewBox="0 0 160 30" preserveAspectRatio="none" aria-hidden="true">
    <path d="M0 14C30 2 50 8 80 14S130 0 160 10V30H0Z" />
    <path d="M0 22C40 10 70 24 100 17S140 14 160 20V30H0Z" />
  </svg>
</div>

<style>
  .sb {
    position: relative;
    box-sizing: border-box;
    width: 100%;
    height: 100%;
    padding: 6cqh 5cqw;
    display: flex;
    flex-direction: column;
    justify-content: space-between;
    overflow: hidden;
    text-shadow: 0 0.2cqh 1.6cqh rgba(0, 0, 40, 0.2);
    background: linear-gradient(#2f7fd6, #8cc4f2);
  }
  .sb.cloud {
    background: linear-gradient(#6f879c, #b5c3cf);
  }
  .sb.rain {
    background: linear-gradient(#3d4c5e, #74869a);
  }
  .sb.night {
    background: linear-gradient(#0b1437, #2b3f7a);
  }
  .orb {
    position: absolute;
    right: 12cqw;
    top: 14cqh;
    width: 20cqh;
    height: 20cqh;
    border-radius: 50%;
    background: #ffe27a;
    box-shadow:
      0 0 0 5cqh rgba(255, 226, 122, 0.22),
      0 0 14cqh 6cqh rgba(255, 226, 122, 0.35);
  }
  .night .orb {
    background: #eef2ff;
    box-shadow:
      0 0 0 4cqh rgba(238, 242, 255, 0.1),
      0 0 12cqh 4cqh rgba(238, 242, 255, 0.2);
  }
  .cloud .orb,
  .rain .orb {
    opacity: 0.35;
  }
  .hills {
    position: absolute;
    left: 0;
    right: 0;
    bottom: 0;
    width: 100%;
    height: 26cqh;
  }
  .hills path {
    fill: rgba(10, 40, 90, 0.28);
  }
  .hills path + path {
    fill: rgba(10, 40, 90, 0.38);
  }
  /* two soft clouds drifting across */
  i {
    position: absolute;
    width: 60cqw;
    height: 26cqh;
    border-radius: 50%;
    background: radial-gradient(closest-side, rgba(255, 255, 255, 0.55), rgba(255, 255, 255, 0));
    animation: drift 80s linear infinite alternate;
  }
  .c1 {
    left: -10cqw;
    top: 22cqh;
  }
  .c2 {
    right: -20cqw;
    top: 48cqh;
    animation-duration: 110s;
    animation-direction: alternate-reverse;
  }
  .night i {
    opacity: 0.25;
  }
  .top,
  .row {
    position: relative;
    z-index: 1;
    display: flex;
    justify-content: space-between;
    font-size: max(4.4cqh, 1rem);
    font-weight: 600;
  }
  .time {
    font-size: max(6cqh, 1.2rem);
    font-weight: 700;
  }
  .temp {
    position: relative;
    font-family: var(--font-rounded);
    font-size: 38cqh;
    line-height: 0.9;
    font-weight: 600;
    letter-spacing: -0.03em;
  }
  .row b {
    font-weight: 700;
  }
  @keyframes drift {
    to {
      transform: translateX(26cqw);
    }
  }
</style>
