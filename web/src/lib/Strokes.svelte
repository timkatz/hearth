<script lang="ts" module>
  // Hearth's own numerals: each figure is a single line, drawn in a box 60 wide and 200 tall.
  // Because the line keeps its thickness however the box is stretched, the same figures
  // work squat or very tall.
  export const STROKES: Record<string, string> = {
    "0": "M10 40A20 20 0 0 1 50 40V160A20 20 0 0 1 10 160Z",
    "1": "M16 44L36 14V190",
    "2": "M10 44A20 20 0 0 1 50 44C50 96 10 126 10 188H50",
    "3": "M10 40A20 20 0 0 1 50 40V74A20 20 0 0 1 30 96A20 20 0 0 1 50 118V160A20 20 0 0 1 10 160",
    "4": "M40 190V12L8 140H52",
    "5": "M48 12H12V90C30 76 50 92 50 120V160A20 20 0 0 1 10 160",
    "6": "M48 38A20 20 0 0 0 10 44V160A20 20 0 0 0 50 160V124A20 20 0 0 0 10 124",
    "7": "M10 12H50L24 190",
    "8": "M30 96A20 20 0 0 1 10 76V40A20 20 0 0 1 50 40V76A20 20 0 0 1 30 96A20 20 0 0 1 50 116V160A20 20 0 0 1 10 160V116A20 20 0 0 1 30 96",
    "9": "M50 76A20 20 0 0 1 10 76V40A20 20 0 0 1 50 40V160A20 20 0 0 1 12 166",
    // two dots, each a zero-length line so the round line cap draws it
    ":": "M12 70h0.01M12 134h0.01",
  };
  const ADVANCE: Record<string, number> = { ":": 24 };
  const DIGIT = 60;
</script>

<script lang="ts">
  let {
    text,
    height = 110,
    gap = 16,
    variant = "line",
    label,
  }: {
    /** Digits and colons. */
    text: string;
    /** How tall the figures are for their 60-unit width. 200 is their natural, very tall, shape. */
    height?: number;
    gap?: number;
    /** line: one solid stroke. duo: a faint wide stroke with a bright thin one inside. */
    variant?: "line" | "duo";
    label?: string;
  } = $props();

  let glyphs = $derived.by(() => {
    let x = 0;
    return text.split("").map((char) => {
      const at = x;
      x += (ADVANCE[char] ?? DIGIT) + gap;
      return { char, at };
    });
  });
  let width = $derived(glyphs.length ? glyphs.at(-1)!.at + (ADVANCE[glyphs.at(-1)!.char] ?? DIGIT) : 0);
</script>

<svg class="strokes {variant}" viewBox="-8 -4 {width + 16} {height + 8}" role="img" aria-label={label ?? text}>
  {#each glyphs as glyph, i (i)}
    {#if variant === "duo"}
      <path class="under" d={STROKES[glyph.char]} transform="translate({glyph.at} 0) scale(1 {height / 200})" vector-effect="non-scaling-stroke" />
    {/if}
    <path class="over" d={STROKES[glyph.char]} transform="translate({glyph.at} 0) scale(1 {height / 200})" vector-effect="non-scaling-stroke" />
  {/each}
</svg>

<style>
  /* Thickness comes from --stroke on the parent, in any CSS length. */
  .strokes {
    display: block;
    width: 100%;
    height: 100%;
    overflow: visible;
  }
  path {
    fill: none;
    stroke: currentColor;
    stroke-width: var(--stroke, 1rem);
    stroke-linecap: round;
    stroke-linejoin: round;
  }
  .duo .under {
    opacity: 0.28;
  }
  .duo .over {
    stroke-width: calc(var(--stroke, 1rem) * 0.26);
  }
</style>
