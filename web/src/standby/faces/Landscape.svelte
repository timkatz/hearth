<script lang="ts">
  // A small landscape that keeps the hour: the sky changes through the day and the sun, then
  // the moon, cross it. The scene and the way it is drawn are chosen per face.
  import { timeText } from "../../lib/format";
  import { summary } from "../summary";
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  let s = $derived(summary({ ...context, hide: [] }));
  let hour = $derived(now.getHours() + now.getMinutes() / 60);

  type Phase = "night" | "dawn" | "day" | "dusk";
  let live = $derived<Phase>(hour < 5.5 || hour >= 20.5 ? "night" : hour < 8 ? "dawn" : hour < 17 ? "day" : "dusk");
  let phase = $derived<Phase>((["dawn", "day", "dusk", "night"] as const).find((p) => p === o.sky) ?? live);
  let scene = $derived(o.scene ?? "hills");
  let style = $derived(o.style ?? "soft");

  // Three layers of land, far to near, for each scene.
  const SCENES: Record<string, [string, string, string]> = {
    hills: ["M0 70C30 55 50 60 80 68S130 50 160 62V100H0Z", "M0 80C40 66 70 82 100 74S140 70 160 78V100H0Z", "M0 90C30 82 60 92 90 86S140 88 160 84V100H0Z"],
    mountains: [
      "M0 72L22 46L36 60L60 30L80 58L100 42L124 66L142 48L160 62V100H0Z",
      "M0 82L26 60L48 78L74 56L98 80L120 64L160 84V100H0Z",
      "M0 92C40 84 80 94 120 88S150 90 160 88V100H0Z",
    ],
    dunes: ["M0 74C40 56 70 64 100 72S140 58 160 66V100H0Z", "M0 84C30 68 60 70 90 82S130 72 160 80V100H0Z", "M0 95C50 78 90 90 160 85V100H0Z"],
    ocean: [
      "M0 64H160V100H0Z",
      "M0 76C10 74 20 78 30 76S50 74 60 76S80 78 90 76S110 74 120 76S140 78 160 76V100H0Z",
      "M0 88C12 85 24 91 36 88S60 85 72 88S96 91 108 88S132 85 144 88S156 90 160 88V100H0Z",
    ],
    forest: [
      "M0 74L8 58L16 74L24 54L32 74L40 60L48 74L56 52L64 74L72 58L80 74L88 54L96 74L104 60L112 74L120 52L128 74L136 58L144 74L152 56L160 74V100H0Z",
      "M0 84L10 64L20 84L30 66L40 84L50 62L60 84L70 68L80 84L90 62L100 84L110 66L120 84L130 62L140 84L150 68L160 84V100H0Z",
      "M0 94L12 72L24 94L36 76L48 94L60 72L72 94L84 78L96 94L108 72L120 94L132 76L144 94L156 74L160 94V100H0Z",
    ],
    city: [
      "M0 70H8V56H16V66H24V48H34V64H42V54H50V70H58V44H68V62H76V52H86V68H94V46H104V60H112V54H120V70H128V50H138V64H146V56H154V70H160V100H0Z",
      "M0 82H10V66H22V78H30V60H42V76H52V68H62V82H72V62H84V78H94V70H104V82H114V64H126V78H136V70H146V82H160V100H0Z",
      "M0 92H160V100H0Z",
    ],
  };
  let land = $derived(SCENES[scene] ?? SCENES.hills!);

  // [sky top, sky bottom, far, mid, near] by art style and time of day.
  type Palette = [string, string, string, string, string];
  const SOFT: Record<Phase, Palette> = {
    night: ["#070b22", "#1c2a5e", "#1d2a55", "#141d40", "#0c1330"],
    dawn: ["#6f7fd0", "#f6b07a", "#8d74b8", "#5d4a94", "#3c2f6c"],
    day: ["#3f93e6", "#bfe3ff", "#6fbf86", "#439568", "#2c7350"],
    dusk: ["#4b3f9e", "#ff8f5e", "#8a5fa6", "#5a3f86", "#382a62"],
  };
  const POSTER: Record<Phase, Palette> = {
    night: ["#0a1030", "#27408b", "#22306e", "#16204f", "#0b1233"],
    dawn: ["#f7c59f", "#ef7b5a", "#c95d63", "#8d3b72", "#4f2a5e"],
    day: ["#fbe3a8", "#f4a259", "#5b8e7d", "#3a6b64", "#1f4a4f"],
    dusk: ["#ffb347", "#e4572e", "#a23e48", "#6c2e4f", "#3a1f3f"],
  };
  const INK: Record<Phase, Palette> = {
    night: ["#15161a", "#2a2c33", "#3a3d46", "#24262d", "#101114"],
    dawn: ["#efe9dd", "#d9cfbd", "#9c968a", "#6a655c", "#34312c"],
    day: ["#f6f2e8", "#e6dfd0", "#a7a195", "#716c62", "#383530"],
    dusk: ["#e8dccb", "#c9b8a0", "#8f8576", "#5e574c", "#2c2924"],
  };
  const SYNTH: Palette = ["#12062e", "#ff3d9a", "#3a1466", "#240b47", "#12062e"];
  // Scenes that aren't green by nature get their own land colors in the two painted styles.
  const LAND: Record<string, Partial<Record<Phase, [string, string, string]>>> = {
    dunes: { day: ["#e9b872", "#d1924a", "#a9682e"], dawn: ["#e8a87c", "#c9785a", "#8e4b45"], dusk: ["#d98a5f", "#a85a4a", "#6b3540"] },
    ocean: { day: ["#2f7fc4", "#2468a8", "#184d85"], dawn: ["#6c7fc0", "#4e5fa2", "#34427c"], dusk: ["#5a4a9a", "#42357c", "#2a2258"], night: ["#14224f", "#0e1a40", "#08112c"] },
    city: { day: ["#8094b8", "#56688f", "#2f3d5e"], dawn: ["#7d6aa8", "#54447f", "#2f2552"], dusk: ["#6a4f92", "#44306a", "#241a40"], night: ["#1b2550", "#111a3c", "#080d24"] },
  };
  let colors = $derived.by<Palette>(() => {
    if (style === "synthwave") return SYNTH;
    if (style === "color") return ["var(--tint-light)", "var(--tint-deep)", "color-mix(in srgb, var(--tint-deep) 78%, #000)", "color-mix(in srgb, var(--tint-deep) 58%, #000)", "color-mix(in srgb, var(--tint-deep) 38%, #000)"];
    const base = (style === "poster" ? POSTER : style === "ink" ? INK : SOFT)[phase];
    const own = style === "ink" ? undefined : LAND[scene]?.[phase];
    return own ? [base[0], base[1], ...own] : base;
  });

  // The sun is up from 6 to 18; the moon takes the other half. Both travel the same arc.
  let fixedHour = $derived(o.sky === "dawn" ? 7 : o.sky === "day" ? 12 : o.sky === "dusk" ? 17.2 : o.sky === "night" ? 23 : hour);
  let sunUp = $derived(fixedHour >= 6 && fixedHour < 18);
  let along = $derived(sunUp ? (fixedHour - 6) / 12 : ((fixedHour + 6) % 24) / 12);
  // The synthwave sun sits on the horizon, in the picture's own coordinates.
  const bodyX = 80;
  const bodyY = 58;
  const bodyR = 22;
  // Everywhere else the sun or moon is placed as a share of the screen, so that whatever the
  // screen's shape it keeps to the part of the sky the clock isn't using. White type over a
  // white moon can't be read.
  let clock = $derived(o.clock ?? "corner");
  let span = $derived<[number, number]>(clock === "corner" ? [58, 90] : clock === "centre" ? [8, 92] : clock === "small" ? [40, 92] : [8, 92]);
  let left = $derived(span[0] + along * (span[1] - span[0]));
  // Under a centred clock the arc stays low, below the type; otherwise it climbs toward the top.
  let top = $derived(clock === "centre" ? 58 - Math.sin(Math.PI * along) * 12 : 56 - Math.sin(Math.PI * along) * 42);
  let dark = $derived(style === "ink" && phase !== "night");
  const stars = [
    [14, 12], [31, 26], [47, 9], [66, 20], [83, 7], [99, 28], [118, 13], [137, 22], [151, 8], [24, 40], [108, 42], [143, 38],
  ];
  // Scattered, not in rows: lit windows across the middle of the skyline.
  const windows = Array.from({ length: 54 }, (_, i) => [3 + ((i * 61 + i * i * 7) % 154), 70 + ((i * i * 13 + i * 5) % 18)]);
  const uid = $props.id();
</script>

<div class="sb clock-{clock} style-{style}" class:dark class:moon={!sunUp} data-part="Scene">
  <svg viewBox="0 0 160 100" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
    <defs>
      <linearGradient id="{uid}-sky" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" style="stop-color: {colors[0]}" />
        <stop offset="1" style="stop-color: {colors[1]}" />
      </linearGradient>
      <linearGradient id="{uid}-sun" x1="0" y1="0" x2="0" y2="1">
        <stop offset="0" stop-color="#ffe45c" />
        <stop offset="1" stop-color="#ff3d9a" />
      </linearGradient>
      <clipPath id="{uid}-bands">
        {#each [0, 1, 2, 3, 4, 5, 6] as band (band)}<rect x="0" y={bodyY - bodyR + band * band * 0.9 + band * 3.2} width="160" height={Math.max(0.8, 4.4 - band * 0.55)} />{/each}
      </clipPath>
    </defs>
    <rect width="160" height="100" fill="url(#{uid}-sky)" />
    {#if (phase === "night" && style !== "ink") || style === "synthwave"}
      {#each stars as [x, y], i (i)}<circle cx={x} cy={y} r={i % 3 === 0 ? 0.7 : 0.45} fill="#fff" opacity="0.8" />{/each}
    {/if}
    {#if style === "synthwave"}<circle cx={bodyX} cy={bodyY} r={bodyR} fill="url(#{uid}-sun)" clip-path="url(#{uid}-bands)" />{/if}
  </svg>
  {#if style !== "synthwave"}<span class="body" data-part="Sky" style:left="{left}%" style:top="{top}%"></span>{/if}
  <svg viewBox="0 0 160 100" preserveAspectRatio="xMidYMid slice" aria-hidden="true">
    <path d={land[0]} style="fill: {colors[2]}" />
    <path d={land[1]} style="fill: {colors[3]}" />
    {#if scene === "city" && (phase === "night" || phase === "dusk" || style === "synthwave")}
      {#each windows as [x, y], i (i)}<rect {x} {y} width="1.1" height="1.5" fill={i % 4 === 0 ? "#ffd27a" : "#ffe9b8"} opacity={0.35 + (i % 5) * 0.12} />{/each}
    {/if}
    <path d={land[2]} style="fill: {colors[4]}" />
    {#if style === "synthwave"}
      <!-- the grid running to the horizon -->
      <g stroke="#ff5fc4" stroke-width="0.35" opacity="0.8">
        {#each [84, 87, 91, 96] as y (y)}<line x1="0" x2="160" y1={y} y2={y} />{/each}
        {#each [-80, -40, -15, 0, 15, 40, 80] as dx (dx)}<line x1={80 + dx * 0.25} y1="82" x2={80 + dx * 2.4} y2="100" />{/each}
      </g>
    {/if}
  </svg>
  {#if scene === "ocean" && style !== "synthwave"}<span class="glint" style:left="{left}%"></span>{/if}
  {#if o.clock !== "hidden"}
    <div class="text" data-part="Clock">
      <div class="time">{timeText(now)}</div>
      {#if o.extra !== "nothing"}
        <div class="date">
          {#if o.extra === "weather"}{s.temperature ? `${s.temperature} ${s.condition ?? ""}` : "Weather not set up"}
          {:else if o.extra === "next-event"}{s.next ? `${s.next.title} · ${s.next.time}` : "Nothing coming up"}
          {:else}{now.toLocaleDateString(undefined, { weekday: "long", month: "long", day: "numeric" })}{/if}
        </div>
      {/if}
    </div>
  {/if}
</div>

<style>
  .sb {
    position: relative;
    width: 100%;
    height: 100%;
    overflow: hidden;
    color: #fff;
  }
  .sb.dark {
    color: #24211d;
  }
  svg {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
  }
  /* The sun or moon: behind the land, in front of the sky. */
  .body {
    position: absolute;
    width: 14cqmin;
    height: 14cqmin;
    margin: -7cqmin 0 0 -7cqmin;
    border-radius: 50%;
    background: #ffe066;
    box-shadow: 0 0 0 6cqmin rgba(255, 243, 176, 0.25);
  }
  .moon .body {
    background: #f1f4ff;
    box-shadow: 0 0 0 6cqmin rgba(223, 230, 255, 0.22);
  }
  .style-poster .body {
    width: 24cqmin;
    height: 24cqmin;
    margin: -12cqmin 0 0 -12cqmin;
    background: #fff1c1;
  }
  .style-ink .body {
    width: 18cqmin;
    height: 18cqmin;
    margin: -9cqmin 0 0 -9cqmin;
    background: #c0442f;
    box-shadow: none;
  }
  .style-ink.moon .body {
    background: #e9e6df;
  }
  /* its light on the water */
  .glint {
    position: absolute;
    top: 64%;
    bottom: 0;
    width: 10cqmin;
    margin-left: -5cqmin;
    background: linear-gradient(rgba(255, 255, 255, 0.22), rgba(255, 255, 255, 0.04));
  }
  .text {
    z-index: 1;
    position: absolute;
    left: 5cqw;
    top: 5cqh;
    text-shadow: 0 0.2cqh 1.6cqh rgba(0, 0, 30, 0.25);
  }
  .dark .text {
    text-shadow: none;
  }
  .clock-centre .text {
    left: 0;
    right: 0;
    top: 16cqh;
    text-align: center;
  }
  .time {
    font-family: var(--font-rounded);
    font-size: min(24cqh, 15cqw);
    line-height: 1;
    font-weight: 700;
    letter-spacing: -0.03em;
    font-variant-numeric: tabular-nums;
  }
  .clock-small .time {
    font-size: min(11cqh, 8cqw);
  }
  .date {
    font-size: max(4.2cqh, 1rem);
    font-weight: 600;
    padding-left: 0.5cqw;
  }
</style>
