<script lang="ts">
  // Pick the face's color and pattern. Changes show at once behind the sheet and are saved.
  import { look, setWallpaper } from "../lib/board.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { PATTERNS, TINTS, tintStyle } from "../lib/wallpapers";

  let current = $derived(look());
</script>

<Sheet title="Wallpaper" onclose={() => (ui.sheet = null)}>
  <div class="swatches">
    {#each TINTS as tint (tint.id)}
      <button
        class="swatch"
        style={tintStyle(tint)}
        aria-label={tint.name}
        aria-pressed={tint.id === current.tint.id}
        onclick={() => setWallpaper({ tint: tint.id })}
      ></button>
    {/each}
  </div>
  <div class="patterns" style={tintStyle(current.tint)}>
    {#each PATTERNS as pattern (pattern.id)}
      <button class="pattern" aria-pressed={pattern.id === current.pattern} onclick={() => setWallpaper({ pattern: pattern.id })}>
        <span class="thumb wp-{pattern.id}"></span>
        <span>{pattern.name}</span>
      </button>
    {/each}
  </div>
</Sheet>

<style>
  .patterns {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(6.25rem, 1fr));
    gap: 0.9rem 0.75rem;
  }
  .pattern {
    padding: 0;
    background: none;
    display: flex;
    flex-direction: column;
    gap: 0.4rem;
    font-size: 0.8125rem;
    font-weight: 500;
    color: var(--label-2);
  }
  .thumb {
    width: 100%;
    aspect-ratio: 1.6;
    border-radius: 0.8rem;
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.16), 0 0.3rem 0.8rem -0.3rem rgba(0, 0, 0, 0.5);
    transition: transform 180ms var(--ease-out);
  }
  .pattern:active .thumb {
    transform: scale(0.96);
  }
  .pattern[aria-pressed="true"] {
    color: #fff;
    font-weight: 600;
  }
  .pattern[aria-pressed="true"] .thumb {
    box-shadow:
      0 0 0 2.5px rgba(28, 28, 34, 1),
      0 0 0 4.5px #fff;
  }
</style>
