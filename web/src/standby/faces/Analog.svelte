<script lang="ts">
  // The traditional watch face. Its dial, numerals, markers and hands are each chosen
  // separately, so one face covers everything from a bold four-numeral dial to a dress watch.
  import type { StandbyProps } from "../types";

  let { now, context }: StandbyProps = $props();
  let o = $derived(context.options ?? {});
  let minutes = $derived(now.getMinutes() + now.getSeconds() / 60);
  let hours = $derived((now.getHours() % 12) + minutes / 60);

  // [dial centre, dial edge, numerals, hands, second hand]
  const DIALS: Record<string, [string, string, string, string, string]> = {
    green: ["#6bb07c", "#4d8a60", "#0f2a1c", "#ffffff", "#ffffff"],
    blush: ["#dcc3c5", "#c6a8ab", "#f6ebeb", "#84425a", "#e7a0b8"],
    cream: ["#f6f1e6", "#e0d6c0", "#2a2622", "#2a2622", "#c0442f"],
    black: ["#1d1e22", "#050506", "#f2f2f4", "#ffffff", "#ff9f0a"],
    navy: ["#27397a", "#0e183a", "#e9edff", "#ffffff", "#ffd60a"],
    silver: ["#e3e5e9", "#b4b8c0", "#1c1d21", "#1c1d21", "#1f6fe0"],
    color: ["var(--tint-light)", "var(--tint-deep)", "#ffffff", "#ffffff", "#ffd60a"],
  };
  let dial = $derived(DIALS[o.dial ?? "green"] ?? DIALS.green!);
  let numerals = $derived(o.numerals ?? "four");
  let markers = $derived(o.markers ?? "none");
  let hands = $derived(o.hands ?? "bold");
  const ROMAN = ["XII", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI"];
  const at = (hour: number, radius: number) => ({ x: Math.sin((hour * Math.PI) / 6) * radius, y: -Math.cos((hour * Math.PI) / 6) * radius });
  const twelve = Array.from({ length: 12 }, (_, i) => i);
  const sixty = Array.from({ length: 60 }, (_, i) => i);
  let date = $derived(now.toLocaleDateString(undefined, { weekday: "short" }).toUpperCase() + " " + now.getDate());
</script>

<div class="sb" style="--c1: {dial[0]}; --c2: {dial[1]}" data-part="Dial">
  <svg viewBox="-100 -100 200 200" role="img" aria-label="Analog clock">
    <g data-part="Markers">
      {#if markers === "ticks"}
        {#each sixty as i (i)}
          <line y1="-96" y2={i % 5 === 0 ? -86 : -91} stroke={dial[2]} stroke-width={i % 5 === 0 ? 2.2 : 0.9} opacity={i % 5 === 0 ? 0.9 : 0.55} transform="rotate({i * 6})" />
        {/each}
      {:else if markers === "batons"}
        {#each twelve as i (i)}
          <rect x={i % 3 === 0 ? -2.4 : -1.5} y="-96" width={i % 3 === 0 ? 4.8 : 3} height={i % 3 === 0 ? 16 : 11} rx="1" fill={dial[2]} transform="rotate({i * 30})" />
        {/each}
      {:else if markers === "dots"}
        {#each twelve as i (i)}<circle cy="-91" r={i % 3 === 0 ? 3.4 : 2} fill={dial[2]} transform="rotate({i * 30})" />{/each}
      {/if}
    </g>
    <g data-part="Numerals" style="font-family: var(--font-rounded)" fill={dial[2]} text-anchor="middle" dominant-baseline="central">
      {#if numerals === "four"}
        <g font-size="58" font-weight="700">
          <text y="-60" letter-spacing="-3">12</text><text x="66">3</text><text y="62">6</text><text x="-66">9</text>
        </g>
      {:else if numerals === "twelve"}
        <g font-size="19" font-weight="600">
          {#each twelve as i (i)}{@const p = at(i, markers === "none" ? 82 : 72)}<text x={p.x} y={p.y}>{i || 12}</text>{/each}
        </g>
      {:else if numerals === "turned"}
        <!-- numerals that lean with the dial, as on a pilot's or a dress watch -->
        <g font-size="17" font-weight="500" opacity="0.9">
          {#each twelve as i (i)}<text y={markers === "none" ? -80 : -70} transform="rotate({i * 30})">{i || 12}</text>{/each}
        </g>
      {:else if numerals === "roman"}
        <g font-size="17" font-weight="600" style="font-family: 'Fraunces Variable', Georgia, serif">
          {#each twelve as i (i)}{@const p = at(i, markers === "none" ? 80 : 70)}<text x={p.x} y={p.y}>{ROMAN[i]}</text>{/each}
        </g>
      {:else if numerals === "quarters"}
        <g font-size="24" font-weight="700">
          <text y={-72}>12</text><text x="74">3</text><text y="74">6</text><text x="-74">9</text>
        </g>
      {/if}
    </g>
    {#if o.date !== "hidden"}
      <text data-part="Extras" class="date" x={numerals === "four" ? -36 : 0} y={numerals === "four" ? 40 : 38} fill={dial[3]} text-anchor="middle" font-size="8.5" font-weight="700" letter-spacing="0.6">{date}</text>
    {/if}
    <g data-part="Hands" fill={dial[3]} stroke={dial[3]} stroke-linecap="round">
      {#if hands === "sword"}
        <path d="M-3.4 6 L0 -52 L3.4 6 Z" stroke="none" transform="rotate({hours * 30})" />
        <path d="M-2.6 8 L0 -84 L2.6 8 Z" stroke="none" transform="rotate({minutes * 6})" />
      {:else if hands === "baton"}
        <rect x="-3" y="-50" width="6" height="60" stroke="none" transform="rotate({hours * 30})" />
        <rect x="-2" y="-82" width="4" height="92" stroke="none" transform="rotate({minutes * 6})" />
      {:else if hands === "thin"}
        <line y1="8" y2="-50" stroke-width="2.6" transform="rotate({hours * 30})" />
        <line y1="8" y2="-82" stroke-width="1.6" transform="rotate({minutes * 6})" />
      {:else}
        <line y1="0" y2="-48" stroke-width="9" transform="rotate({hours * 30})" />
        <line y1="0" y2="-80" stroke-width="7" transform="rotate({minutes * 6})" />
      {/if}
      {#if o.seconds !== "hidden"}
        <line y1="16" y2="-88" stroke={dial[4]} stroke-width="1.2" transform="rotate({now.getSeconds() * 6})" />
        <circle r="3" fill={dial[4]} stroke="none" />
      {:else}
        <circle r="3.4" stroke="none" />
      {/if}
    </g>
  </svg>
</div>

<style>
  .sb {
    width: 100%;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    background: radial-gradient(circle at 50% 45%, var(--c1), var(--c2));
  }
  svg {
    height: 96%;
    max-width: 96%;
    overflow: visible;
  }
  .date {
    opacity: 0.85;
  }
</style>
