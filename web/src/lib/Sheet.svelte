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
    background: rgba(0, 0, 10, 0.42);
    animation: fade-in 220ms ease-out;
  }
  .sheet {
    position: absolute;
    z-index: 5;
    left: 50%;
    bottom: 1rem;
    transform: translateX(-50%);
    box-sizing: border-box;
    width: min(44rem, calc(100% - 2rem));
    max-height: calc(100% - 2rem);
    overflow-y: auto;
    scrollbar-width: none;
    padding: 1.35rem 1.5rem 1.6rem;
    border-radius: var(--r-panel);
    display: flex;
    flex-direction: column;
    gap: 1.25rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline), inset 0 1px 0 rgba(255, 255, 255, 0.1), var(--panel-shadow);
    color: #fff;
    animation: panel-in 380ms var(--ease-out);
  }
  .sheet.wide {
    width: min(68rem, calc(100% - 2rem));
    /* An editor with tabs keeps one height, so switching tabs doesn't move it about. */
    height: min(44rem, calc(100% - 2rem));
  }
  header {
    display: flex;
    justify-content: space-between;
    align-items: center;
  }
  h2 {
    margin: 0;
    font-size: 1.3125rem;
    font-weight: 700;
    letter-spacing: -0.015em;
  }
  .buttons {
    display: flex;
    gap: 0.5rem;
  }
  .remove {
    height: 2.25rem;
    padding: 0 0.95rem;
    border-radius: var(--r-control);
    background: rgba(255, 69, 58, 0.16);
    color: #ff6961;
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .done {
    height: 2.25rem;
    padding: 0 1.05rem;
    border-radius: var(--r-control);
    background: var(--accent);
    color: #fff;
    font-size: 0.9375rem;
    font-weight: 600;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.22);
  }
  .done:active,
  .remove:active {
    opacity: 0.75;
  }
  /* Controls shared by every sheet. */
  /* Not inside .live-preview: a face shown there keeps its own styles. */
  .sheet :global(.label:not(.live-preview *)) {
    padding-left: 0.15rem;
    font-size: 0.8125rem;
    font-weight: 600;
    letter-spacing: 0.005em;
    color: var(--label-2);
  }
  .sheet :global(.group:not(.live-preview *)) {
    display: flex;
    flex-direction: column;
    gap: 0.5rem;
  }
  .sheet :global(.segments:not(.live-preview *)) {
    display: grid;
    grid-auto-flow: column;
    grid-auto-columns: 1fr;
    gap: 2px;
    padding: 2px;
    border-radius: 0.75rem;
    background: var(--fill);
  }
  .sheet :global(.segments button:not(.live-preview *)) {
    min-height: 2.375rem;
    padding: 0.2rem 0.5rem;
    border-radius: 0.62rem;
    background: none;
    font-size: 0.9rem;
    font-weight: 600;
    line-height: 1.15;
    color: rgba(255, 255, 255, 0.92);
    transition: background 160ms ease;
  }
  .sheet :global(.segments button[aria-pressed="true"]:not(.live-preview *)) {
    background: var(--fill-selected);
    color: #fff;
    box-shadow: 0 1px 3px rgba(0, 0, 0, 0.28), inset 0 0 0 0.5px rgba(255, 255, 255, 0.1), inset 0 1px 0 rgba(255, 255, 255, 0.12);
  }
  .sheet :global(input[type="text"]:not(.live-preview *)),
  .sheet :global(select:not(.live-preview *)) {
    height: 2.5rem;
    padding: 0 0.85rem;
    border: 0;
    border-radius: var(--r-control);
    background: var(--fill);
    color: #fff;
    font: inherit;
    font-size: 1rem;
  }
  .sheet :global(input::placeholder) {
    color: var(--label-3);
  }
  .sheet :global(.row:not(.live-preview *)) {
    display: flex;
    gap: 0.6rem;
  }
  .sheet :global(.plain:not(.live-preview *)) {
    flex: 1;
    min-height: 2.5rem;
    padding: 0 0.9rem;
    border-radius: var(--r-control);
    background: var(--fill);
    font-size: 0.9375rem;
    font-weight: 600;
    transition: background 160ms ease;
  }
  .sheet :global(.plain:disabled:not(.live-preview *)) {
    opacity: 0.4;
  }
  .sheet :global(.danger:not(.live-preview *)) {
    color: #ff6961;
  }
  .sheet :global(.swatches:not(.live-preview *)) {
    display: flex;
    flex-wrap: wrap;
    gap: 0.7rem;
  }
  .sheet :global(.swatch:not(.live-preview *)) {
    width: 2.5rem;
    height: 2.5rem;
    border-radius: 50%;
    background: linear-gradient(160deg, var(--tint-light), var(--tint-deep));
    box-shadow: inset 0 0 0 1px rgba(255, 255, 255, 0.28), inset 0 1px 0 rgba(255, 255, 255, 0.35);
  }
  .sheet :global(.swatch[aria-pressed="true"]:not(.live-preview *)) {
    box-shadow:
      inset 0 0 0 1px rgba(255, 255, 255, 0.28),
      0 0 0 2.5px rgba(28, 28, 34, 1),
      0 0 0 4.5px #fff;
  }
</style>
