<script lang="ts">
  // Digits drawn the way a liquid-crystal watch draws them: seven bars a digit, with the
  // unlit bars faintly visible behind, as they are on real glass.
  let { text, ghost = true }: { text: string; ghost?: boolean } = $props();

  //      a
  //    f   b
  //      g
  //    e   c
  //      d
  const BARS: Record<string, string> = {
    a: "M2.2 1 L3.2 0 H8.8 L9.8 1 L8.8 2 H3.2 Z",
    b: "M10 1.2 L11 2.2 V8.3 L10 9.3 L9 8.3 V2.2 Z",
    c: "M10 10.7 L11 11.7 V17.8 L10 18.8 L9 17.8 V11.7 Z",
    d: "M2.2 19 L3.2 18 H8.8 L9.8 19 L8.8 20 H3.2 Z",
    e: "M2 10.7 L3 11.7 V17.8 L2 18.8 L1 17.8 V11.7 Z",
    f: "M2 1.2 L3 2.2 V8.3 L2 9.3 L1 8.3 V2.2 Z",
    g: "M2.2 10 L3.2 9 H8.8 L9.8 10 L8.8 11 H3.2 Z",
  };
  const LIT: Record<string, string> = {
    "0": "abcdef", "1": "bc", "2": "abged", "3": "abgcd", "4": "fgbc", "5": "afgcd",
    "6": "afgedc", "7": "abc", "8": "abcdefg", "9": "abfgcd", "-": "g", " ": "",
  };
  const ADVANCE = 13;
  const COLON = 5;
  let glyphs = $derived.by(() => {
    let x = 0;
    return [...text].map((char) => {
      const at = x;
      x += char === ":" ? COLON : ADVANCE;
      return { char, at };
    });
  });
  let width = $derived(glyphs.reduce((w, g) => w + (g.char === ":" ? COLON : ADVANCE), 0) - 1);
</script>

<svg viewBox="0 0 {width} 20" aria-hidden="true">
  <g transform="skewX(-5)" transform-origin="0 20">
    {#each glyphs as glyph, i (i)}
      {#if glyph.char === ":"}
        <rect x={glyph.at + 0.9} y="5.4" width="2.1" height="2.1" />
        <rect x={glyph.at + 0.9} y="12.5" width="2.1" height="2.1" />
      {:else}
        <g transform="translate({glyph.at} 0)">
          {#each Object.entries(BARS) as [bar, d] (bar)}
            {#if (LIT[glyph.char] ?? "").includes(bar)}<path {d} />{:else if ghost}<path {d} class="off" />{/if}
          {/each}
        </g>
      {/if}
    {/each}
  </g>
</svg>

<style>
  svg {
    display: block;
    height: 100%;
    width: auto;
    max-width: 100%;
    fill: currentColor;
    overflow: visible;
  }
  .off {
    opacity: 0.07;
  }
</style>
