<script lang="ts">
  // The sky as the background: its color follows the conditions and the time of day.
  import { conditionText, timeText } from "../../lib/format";
  import { home } from "../../lib/home.svelte";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let s = $derived(summary(context));
  let weather = $derived(home.live(context.weather));
  let o = $derived(context.options ?? {});
  // "Try a sky" shows a condition without waiting for the weather to oblige.
  const TRY: Record<string, string> = { sunny: "sunny", cloudy: "cloudy", rain: "rainy", storm: "lightning-rainy", snow: "snowy", fog: "fog", night: "clear-night" };
  let state = $derived(TRY[o.preview ?? ""] ?? weather?.state ?? "");
  let night = $derived(o.preview === "night" || ((o.preview ?? "live") === "live" && (home.get(context.sun)?.state === "below_horizon" || weather?.state === "clear-night")));
  let sky = $derived.by(() => {
    if (/lightning/.test(state)) return "storm";
    if (/snow|hail/.test(state)) return "snow";
    if (/rain|pour/.test(state)) return "rain";
    if (/fog/.test(state)) return "fog";
    if (night) return "night";
    if (/cloud|wind/.test(state)) return "cloud";
    return "clear";
  });
  let humidity = $derived(weather?.attributes.humidity);
  let wind = $derived(weather?.attributes.wind_speed);
  let big = $derived(o.big === "inside" ? (s.inside ?? "--") : o.big === "time" ? timeText(now) : (s.temperature ?? s.inside ?? "--"));
  // Fixed positions, so the rain and snow don't jump each time the clock ticks.
  const drops = Array.from({ length: 44 }, (_, i) => ({ x: (i * 37) % 100, delay: ((i * 53) % 100) / 50, speed: 0.55 + ((i * 29) % 40) / 100 }));
  const flakes = Array.from({ length: 36 }, (_, i) => ({ x: (i * 41) % 100, delay: ((i * 47) % 100) / 12, speed: 6 + ((i * 31) % 50) / 10, size: 0.5 + ((i * 17) % 10) / 12 }));
  const stars = Array.from({ length: 40 }, (_, i) => ({ x: (i * 43) % 100, y: (i * 29) % 62, delay: ((i * 37) % 50) / 10 }));
</script>

<div class="sb {sky} look-{o.look ?? 'sky'}" class:still={o.motion === "still"} class:dark-sky={night} data-part="Sky">
  {#if (o.look ?? "sky") === "sky"}
    {#if night || sky === "storm"}
      {#each stars as star, i (i)}<b class="star" style:left="{star.x}%" style:top="{star.y}%" style:animation-delay="{star.delay}s"></b>{/each}
    {/if}
    <span class="orb"></span>
    <i class="c1"></i>
    <i class="c2"></i>
    {#if sky === "cloud" || sky === "rain" || sky === "storm" || sky === "snow" || sky === "fog"}<i class="c3"></i>{/if}
    {#if sky === "rain" || sky === "storm"}
      {#each drops as drop, i (i)}<b class="drop" style:left="{drop.x}%" style:animation-delay="-{drop.delay}s" style:animation-duration="{drop.speed}s"></b>{/each}
    {/if}
    {#if sky === "snow"}
      {#each flakes as flake, i (i)}<b class="flake" style:left="{flake.x}%" style:animation-delay="-{flake.delay}s" style:animation-duration="{flake.speed}s" style:--size="{flake.size}cqh"></b>{/each}
    {/if}
    {#if sky === "storm"}<span class="flash"></span>{/if}
    {#if sky === "fog"}<span class="mist"></span>{/if}
  {/if}
  <div class="top">
    <span class="place">{weather?.name ?? "Weather"}</span>
    {#if o.big !== "time"}<span class="time">{timeText(now)}</span>{/if}
  </div>
  <div class="temp" class:long={o.big === "time"} data-part="Number">{big}</div>
  <div class="row">
    <span><b>{o.preview && o.preview !== "live" ? conditionText({ state } as never) : s.condition || (weather ? "" : "No weather source")}</b></span>
    {#if o.big !== "outside" && o.big !== undefined && s.temperature}<span><b>{s.temperature}</b> Outside</span>{/if}
    {#if typeof humidity === "number"}<span><b>{humidity}%</b> Humidity</span>{/if}
    {#if typeof wind === "number"}<span><b>{Math.round(wind)}</b> Wind</span>{/if}
    {#if s.inside && o.big !== "inside"}<span><b>{s.inside}</b> Inside</span>{/if}
  </div>
  {#if o.ground !== "none" && (o.look ?? "sky") === "sky"}
    <svg class="hills" data-part="Ground" viewBox="0 0 160 30" preserveAspectRatio="none" aria-hidden="true">
      <path d="M0 14C30 2 50 8 80 14S130 0 160 10V30H0Z" />
      <path d="M0 22C40 10 70 24 100 17S140 14 160 20V30H0Z" />
    </svg>
  {/if}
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
  .sb.storm {
    background: linear-gradient(#1c2230, #4a5568);
  }
  .sb.snow {
    background: linear-gradient(#8fa3b8, #dfe7ee);
  }
  .sb.fog {
    background: linear-gradient(#8a949c, #c9cfd3);
  }
  .sb.dark-sky.cloud,
  .sb.dark-sky.rain,
  .sb.dark-sky.snow,
  .sb.dark-sky.fog {
    background: linear-gradient(#141b2d, #3a465c);
  }
  /* Minimal: the same colors, nothing in the sky. Night glass: near black, for a dark room. */
  .sb.look-night-glass {
    background: radial-gradient(120% 90% at 50% 0%, #1a2033 0%, #05060a 75%);
  }
  .star {
    position: absolute;
    width: 0.5cqh;
    height: 0.5cqh;
    border-radius: 50%;
    background: #fff;
    animation: twinkle 4s ease-in-out infinite alternate;
  }
  .drop {
    position: absolute;
    top: -12cqh;
    width: 0.25cqh;
    height: 9cqh;
    border-radius: 1cqh;
    background: linear-gradient(rgba(255, 255, 255, 0), rgba(255, 255, 255, 0.55));
    transform: rotate(12deg);
    animation: fall linear infinite;
  }
  .flake {
    position: absolute;
    top: -4cqh;
    width: var(--size);
    height: var(--size);
    border-radius: 50%;
    background: rgba(255, 255, 255, 0.9);
    animation: snow linear infinite;
  }
  .flash {
    position: absolute;
    inset: 0;
    background: #dfe8ff;
    opacity: 0;
    animation: flash 9s linear infinite;
  }
  .mist {
    position: absolute;
    inset: 30% -20% 0;
    background: linear-gradient(rgba(255, 255, 255, 0), rgba(255, 255, 255, 0.5) 40%, rgba(255, 255, 255, 0.25));
    animation: drift 60s ease-in-out infinite alternate;
  }
  .storm .orb,
  .snow .orb,
  .fog .orb {
    opacity: 0.15;
  }
  .c3 {
    left: 20cqw;
    top: 4cqh;
    width: 80cqw;
    animation-duration: 140s;
  }
  .rain i,
  .storm i {
    background: radial-gradient(closest-side, rgba(40, 50, 66, 0.7), rgba(40, 50, 66, 0));
  }
  .still :is(i, .star, .drop, .flake, .flash, .mist) {
    animation: none;
  }
  .still :is(.drop, .flake) {
    top: calc(var(--y, 40) * 1%);
    display: none;
  }
  .temp.long {
    font-size: min(30cqh, 22cqw);
  }
  @keyframes twinkle {
    from { opacity: 0.25; }
    to { opacity: 0.95; }
  }
  @keyframes fall {
    to { transform: translate(-14cqh, 120cqh) rotate(12deg); }
  }
  @keyframes snow {
    to { transform: translate(6cqw, 110cqh); }
  }
  @keyframes flash {
    0%, 91%, 94%, 100% { opacity: 0; }
    92% { opacity: 0.75; }
    93% { opacity: 0.1; }
    93.5% { opacity: 0.55; }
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
