<script lang="ts">
  // A panel that rises from the bottom of whatever it sits in, for choosing and changing things.
  import type { Snippet } from "svelte";

  let {
    title,
    onclose,
    children,
    remove,
    wide = false,
  }: {
    title: string;
    onclose: () => void;
    children: Snippet;
    /** When given, a Remove button sits in the header, where it can't scroll out of sight. */
    remove?: () => void;
    /** Room for a live preview beside the options. */
    wide?: boolean;
  } = $props();
</script>

<!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_static_element_interactions -->
<div class="scrim" onclick={onclose}></div>
<div class="sheet" class:wide role="dialog" aria-label={title}>
  <header>
    <h2>{title}</h2>
    <div class="buttons">
      {#if remove}<button class="remove" onclick={remove}>Remove</button>{/if}
      <button class="done" onclick={onclose}>Done</button>
    </div>
  </header>
  {@render children()}
</div>

<style>
  .scrim {
    position: absolute;
    inset: 0;
    z-index: 4;
    background: rgba(0, 0, 20, 0.5);
  }
  .sheet {
    position: absolute;
    z-index: 5;
    left: 50%;
    bottom: 1rem;
    transform: translateX(-50%);
    box-sizing: border-box;
    width: min(46rem, calc(100% - 2rem));
    max-height: calc(100% - 2rem);
    overflow-y: auto;
    padding: 1.25rem 1.5rem 1.5rem;
    border-radius: 1.5rem;
    display: flex;
    flex-direction: column;
    gap: 1.1rem;
    background: #1c1c26;
    box-shadow:
      inset 0 0 0 1px rgba(255, 255, 255, 0.14),
      0 2rem 5rem rgba(0, 0, 0, 0.5);
    color: #fff;
  }
  .sheet.wide {
    width: min(68rem, calc(100% - 2rem));
  }
  header {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  h2 {
    margin: 0;
    font-size: 1.375rem;
    font-weight: 700;
  }
  .buttons {
    display: flex;
    gap: 0.5rem;
  }
  .remove {
    height: 2.75rem;
    padding: 0 1.2rem;
    border-radius: 0.8rem;
    background: rgba(255, 69, 58, 0.22);
    color: #ff8a80;
    font-weight: 700;
  }
  .done {
    height: 2.75rem;
    padding: 0 1.3rem;
    border-radius: 0.8rem;
    background: #fff;
    color: #1c1c1e;
    font-weight: 700;
  }
  /* Controls shared by every sheet. */
  .sheet :global(.label) {
    font-size: 0.875rem;
    font-weight: 600;
    color: rgba(255, 255, 255, 0.7);
  }
  .sheet :global(.group) {
    display: flex;
    flex-direction: column;
    gap: 0.45rem;
  }
  .sheet :global(.segments) {
    display: grid;
    grid-auto-flow: column;
    grid-auto-columns: 1fr;
    gap: 0.25rem;
    padding: 0.25rem;
    border-radius: 0.9rem;
    background: rgba(255, 255, 255, 0.1);
  }
  .sheet :global(.segments button) {
    height: 2.75rem;
    border-radius: 0.7rem;
    background: none;
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .sheet :global(.segments button[aria-pressed="true"]) {
    background: #fff;
    color: #1c1c1e;
  }
  .sheet :global(input[type="text"]),
  .sheet :global(select) {
    height: 2.75rem;
    padding: 0 0.9rem;
    border: 0;
    border-radius: 0.9rem;
    background: rgba(255, 255, 255, 0.12);
    color: #fff;
    font: inherit;
    font-size: 1rem;
  }
  .sheet :global(input::placeholder) {
    color: rgba(255, 255, 255, 0.5);
  }
  .sheet :global(.row) {
    display: flex;
    gap: 0.6rem;
  }
  .sheet :global(.plain) {
    flex: 1;
    height: 2.75rem;
    border-radius: 0.9rem;
    background: rgba(255, 255, 255, 0.12);
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .sheet :global(.plain:disabled) {
    opacity: 0.4;
  }
  .sheet :global(.danger) {
    color: #ff8a80;
  }
  .sheet :global(.swatches) {
    display: flex;
    flex-wrap: wrap;
    gap: 0.75rem;
  }
  .sheet :global(.swatch) {
    width: 3rem;
    height: 3rem;
    border-radius: 50%;
    background: linear-gradient(160deg, var(--tint-light), var(--tint-deep));
    box-shadow: inset 0 0 0 1.5px rgba(255, 255, 255, 0.3);
  }
  .sheet :global(.swatch[aria-pressed="true"]) {
    box-shadow:
      0 0 0 3px rgba(18, 18, 28, 1),
      0 0 0 6px #fff;
  }
</style>
