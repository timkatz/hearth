<script lang="ts">
  // A small landscape that keeps the hour: the sky changes color through the day, and the
  // sun, then the moon, cross it.
  import { timeText } from "../../lib/format";
  import type { StandbyProps } from "../types";

  let { now }: StandbyProps = $props();
  let hour = $derived(now.getHours() + now.getMinutes() / 60);

  type Phase = "night" | "dawn" | "day" | "dusk";
  let phase = $derived<Phase>(hour < 5.5 || hour >= 20.5 ? "night" : hour < 8 ? "dawn" : hour < 17 ? "day" : "dusk");
  const SKY: Record<Phase, [string, string]> = {
    night: ["#070b22", "#1c2a5e"],
    dawn: ["#6f7fd0", "#f6b07a"],
    day: ["#3f93e6", "#bfe3ff"],
    dusk: ["#4b3f9e", "#ff8f5e"],
  };
  const HILLS: Record<Phase, [string, string, string]> = {
    night: ["#1d2a55", "#141d40", "#0c1330"],
    dawn: ["#8d74b8", "#5d4a94", "#3c2f6c"],
    day: ["#6fbf86", "#439568", "#2c7350"],
    dusk: ["#8a5fa6", "#5a3f86", "#382a62"],
  };
  // The sun is up from 6 to 18; the moon takes the other half. Both travel the same arc.
  let sunUp = $derived(hour >= 6 && hour < 18);
  let along = $derived(sunUp ? (hour - 6) / 12 : ((hour + 6) % 24) / 12);
  let bodyX = $derived(12 + along * 136);
  let bodyY = $derived(64 - Math.sin(Math.PI * along) * 46);
  const stars = [
    [14, 12], [31, 26], [47, 9], [66, 20], [83, 7], [99, 28], [118, 13], [137, 22], [151, 8], [24, 40], [108, 42], [143, 38],
  ];
</script>

<div class="sb">
  <svg viewBox="0 0 160 100" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
    <defs>
      <linearGradient id="landscape-sky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color={SKY[phase][0]} />
        <stop offset="1" stop-color={SKY[phase][1]} />
      </linearGradient>
    </defs>
    <rect width="160" height="100" fill="url(#landscape-sky)" />
    {#if phase === "night"}
      {#each stars as [x, y], i (i)}<circle cx={x} cy={y} r={i % 3 === 0 ? 0.7 : 0.45} fill="#fff" opacity="0.8" />{/each}
    {/if}
    <circle cx={bodyX} cy={bodyY} r="13" fill={sunUp ? "#fff3b0" : "#dfe6ff"} opacity="0.25" />
    <circle cx={bodyX} cy={bodyY} r="7" fill={sunUp ? "#ffe066" : "#f1f4ff"} />
    <path d="M0 70C30 55 50 60 80 68S130 50 160 62V100H0Z" fill={HILLS[phase][0]} />
    <path d="M0 80C40 66 70 82 100 74S140 70 160 78V100H0Z" fill={HILLS[phase][1]} />
    <path d="M0 90C30 82 60 92 90 86S140 88 160 84V100H0Z" fill={HILLS[phase][2]} />
  </svg>
  <div class="text">
    <div class="time">{timeText(now)}</div>
    <div class="date">{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}</div>
  </div>
</div>

<style>
  .sb {
    position: relative;
    width: 100%;
    height: 100%;
    overflow: hidden;
  }
  svg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
  }
  .text {
    position: absolute;
    left: 5cqw;
    top: 5cqh;
    text-shadow: 0 0.2cqh 1.6cqh rgba(0, 0, 30, 0.25);
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(24cqh, 15cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .date {
    font-size: max(4.2cqh, 1rem);
    font-weight: 600;
    padding-left: 0.5cqw;
  }
</style>
