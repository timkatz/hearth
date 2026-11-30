<script lang="ts">
  // A modular face: one color family, and a grid of glass widgets that fills in order.
  // Press and hold the wallpaper (any gap between tiles) to rearrange and change it.
  import type { Face } from "../../../shared/layout";
  import { flip } from "svelte/animate";
  import { board, look, placeWidget, removeWidget, saveBoard } from "../lib/board.svelte";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { ui } from "../lib/ui.svelte";
  import { tintStyle } from "../lib/wallpapers";
  import { widgets } from "../widgets";
  import { kindOf } from "../widgets/catalog";
  import AddSheet from "./AddSheet.svelte";
  import DetailCard from "./DetailCard.svelte";
  import SettingsSheet from "./SettingsSheet.svelte";
  import WallpaperSheet from "./WallpaperSheet.svelte";
  import WidgetSheet from "./WidgetSheet.svelte";

  let { face }: { face: Face } = $props();
  let wallpaper = $derived(look());

  // Everything fits on one screen: if the widgets need more rows than the setting asks for,
  // the rows get shorter rather than running off the bottom. The browser places the tiles,
  // so the number of rows it used is read back from the grid.
  let grid = $state<HTMLElement>();
  let rowsUsed = $state(0);
  let fit = $state(1);
  function countRows() {
    if (!grid) return;
    const tracks = getComputedStyle(grid).gridTemplateRows;
    rowsUsed = tracks === "none" ? 0 : tracks.split(" ").length;
    ui.rowsNeeded = rowsUsed;
    // Tiles are drawn for rows of a comfortable height. When more rows than that must share
    // the screen, each tile's contents are scaled down to suit rather than cut off.
    const row = parseFloat(tracks);
    const rem = parseFloat(getComputedStyle(document.documentElement).fontSize) || 16;
    fit = Number.isFinite(row) && row > 0 ? Math.min(1, Math.max(0.5, row / (7 * rem))) : 1;
  }
  $effect(() => {
    // re-count whenever what is on the face, or how wide the grid is, changes
    void board.layout?.faces[0]?.widgets.map((w) => `${w.id}${w.w}${w.h}`).join();
    void board.layout?.faces[0]?.columns;
    const frame = requestAnimationFrame(countRows);
    const observer = grid ? new ResizeObserver(countRows) : undefined;
    if (grid) observer!.observe(grid);
    return () => {
      cancelAnimationFrame(frame);
      observer?.disconnect();
    };
  });
  // ?glass=frosted tries another glass for this visit without saving it.
  let glass = $derived(new URLSearchParams(location.search).get("glass") ?? board.layout?.faces[0]?.glass ?? "standard");

  const HOLD_MS = 550;
  let holdTimer: ReturnType<typeof setTimeout> | undefined;
  function pressed(event: PointerEvent) {
    // Only a press on the wallpaper itself counts, not one on a tile.
    const target = event.target as HTMLElement;
    if (target !== event.currentTarget && target.tagName !== "MAIN") return;
    holdTimer = setTimeout(() => (ui.edit = true), HOLD_MS);
  }
  const released = () => clearTimeout(holdTimer);

  // Holding a tile opens its detail card. The tap that ends the hold must not also count as a tap on the tile.
  let tileTimer: ReturnType<typeof setTimeout> | undefined;
  let held = false;
  function tilePressed(id: string) {
    held = false;
    tileTimer = setTimeout(() => {
      held = true;
      ui.detail = id;
    }, HOLD_MS);
  }
  const tileReleased = () => clearTimeout(tileTimer);
  function swallowAfterHold(event: MouseEvent) {
    if (!held) return;
    held = false;
    event.stopPropagation();
    event.preventDefault();
  }

  // Editing: drag a tile over another to take its place; a press that doesn't move opens its settings.
  const DRAG_START_PX = 10;
  const SETTLE_MS = 220; // let tiles finish sliding before the next swap, or they flicker
  let dragging = $state<string | null>(null);
  let lifted = $state(false); // the press has turned into a drag
  let dragFrom = { x: 0, y: 0, lastSwap: 0 };

  function grab(event: PointerEvent, id: string) {
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
    dragFrom = { x: event.clientX, y: event.clientY, lastSwap: 0 };
    lifted = false;
    dragging = id;
  }
  function drag(event: PointerEvent) {
    if (!dragging) return;
    if (!lifted && Math.hypot(event.clientX - dragFrom.x, event.clientY - dragFrom.y) < DRAG_START_PX) return;
    lifted = true;
    if (performance.now() - dragFrom.lastSwap < SETTLE_MS) return;
    const over = document
      .elementsFromPoint(event.clientX, event.clientY)
      .map((element) => (element as HTMLElement).closest<HTMLElement>("[data-widget]"))
      .find((cell) => cell && cell.dataset.widget !== dragging);
    const index = board.layout?.faces[0]?.widgets.findIndex((w) => w.id === over?.dataset.widget) ?? -1;
    if (index < 0) return;
    placeWidget(dragging, index);
    dragFrom.lastSwap = performance.now();
  }
  function drop(id: string) {
    if (dragging && lifted) void saveBoard();
    else if (dragging) ui.sheet = { kind: "widget", id };
    dragging = null;
    lifted = false;
  }

  // Editing: drag the corner grip to resize a tile, a grid cell at a time.
  const MAX_ROWS_TALL = 3;
  let resizing = $state<{ id: string; x: number; y: number; w: number; h: number; unitX: number; unitY: number } | null>(null);
  function resizeStart(event: PointerEvent, widget: { id: string; w: number; h: number }) {
    const cell = (event.currentTarget as HTMLElement).closest<HTMLElement>(".cell");
    if (!cell || !grid) return;
    event.stopPropagation();
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
    const gap = parseFloat(getComputedStyle(grid).columnGap) || 0;
    // one cell plus one gap: how far the pointer travels to add or drop a cell
    const unitX = (cell.offsetWidth - gap * (widget.w - 1)) / widget.w + gap;
    const unitY = (cell.offsetHeight - gap * (widget.h - 1)) / widget.h + gap;
    resizing = { id: widget.id, x: event.clientX, y: event.clientY, w: widget.w, h: widget.h, unitX, unitY };
  }
  function resizeMove(event: PointerEvent) {
    const widget = resizing && board.layout?.faces[0]?.widgets.find((w) => w.id === resizing!.id);
    if (!resizing || !widget) return;
    const columns = board.layout?.faces[0]?.columns ?? 6;
    widget.w = Math.min(columns, Math.max(1, Math.round(resizing.w + (event.clientX - resizing.x) / resizing.unitX)));
    widget.h = Math.min(MAX_ROWS_TALL, Math.max(1, Math.round(resizing.h + (event.clientY - resizing.y) / resizing.unitY)));
  }
  function resizeEnd() {
    if (resizing) void saveBoard();
    resizing = null;
  }

  // Shown once, so the way into editing isn't a secret.
  const HINT_KEY = "hearth:edit-hint-seen";
  let hint = $state(false);
  $effect(() => {
    try {
      if (!localStorage.getItem(HINT_KEY)) hint = true;
    } catch {
      /* storage unavailable: no hint */
    }
  });
  function dismissHint() {
    hint = false;
    try {
      localStorage.setItem(HINT_KEY, "1");
    } catch {
      /* nothing to remember it with */
    }
  }
  $effect(() => {
    if (ui.edit && hint) dismissHint();
  });

  function done() {
    ui.edit = false;
    ui.sheet = null;
  }
  const label = (widget: Face["widgets"][number]) => widget.name || home.name(widget.entity) || kindOf(widget.type)?.name || widget.type;
</script>

<div class="host">
  <div
    class="face wp-{wallpaper.pattern} glass-{glass}"
    class:editing={ui.edit}
    style={tintStyle(wallpaper.tint)}
    role="presentation"
    onpointerdown={pressed}
    onpointerup={released}
    onpointerleave={released}
    onpointermove={released}
    oncontextmenu={(event) => event.preventDefault()}
  >
    <main bind:this={grid} style:--columns={face.columns} style:--rows={Math.max(face.rows, rowsUsed)} style:--fit={fit}>
      {#each face.widgets as widget (widget.id)}
        {@const Tile = widgets[widget.type]}
        <div
          class="cell"
          class:w2={widget.w >= 2}
          class:h2={widget.h >= 2}
          class:lifted={lifted && dragging === widget.id}
          data-widget={widget.id}
          style:--w={widget.w}
          style:--h={widget.h}
          animate:flip={{ duration: 220 }}
        >
          <div
            class="inner"
            role="presentation"
            onpointerdown={() => tilePressed(widget.id)}
            onpointerup={tileReleased}
            onpointerleave={tileReleased}
            onpointercancel={tileReleased}
            onclickcapture={swallowAfterHold}
            oncontextmenu={(event) => event.preventDefault()}
          >
            <Tile {widget} />
          </div>
          {#if ui.edit}
            <!-- While editing, a tile is only a handle: tapping it opens its settings. -->
            <button
              class="handle"
              class:chosen={ui.sheet?.kind === "widget" && ui.sheet.id === widget.id}
              aria-label="Move or change {label(widget)}"
              onpointerdown={(event) => grab(event, widget.id)}
              onpointermove={drag}
              onpointerup={() => drop(widget.id)}
              onpointercancel={() => (dragging = null)}
              onkeydown={(event) => event.key === "Enter" && (ui.sheet = { kind: "widget", id: widget.id })}
            ></button>
            <button
              class="grip"
              class:active={resizing?.id === widget.id}
              aria-label="Resize {label(widget)}"
              onpointerdown={(event) => resizeStart(event, widget)}
              onpointermove={resizeMove}
              onpointerup={resizeEnd}
              onpointercancel={resizeEnd}
            >
              <svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 10v8a2 2 0 0 1-2 2h-8" /><path d="M20 15v3a2 2 0 0 1-2 2h-3" opacity="0.55" /></svg>
            </button>
            {#if resizing?.id === widget.id}<span class="size">{widget.w} × {widget.h}</span>{/if}
            <button class="remove" aria-label="Remove {label(widget)}" onclick={() => removeWidget(widget.id)}>
              <Icon name="minus" size="1rem" />
            </button>
          {/if}
        </div>
      {/each}
    </main>
  </div>

  {#if ui.edit && !ui.sheet}
    <div class="toolbar" role="toolbar" aria-label="Edit face">
      <button onclick={() => (ui.sheet = { kind: "add" })} aria-label="Add widget">Add<span class="long">&nbsp;widget</span></button>
      <button onclick={() => (ui.sheet = { kind: "wallpaper" })}>Wallpaper</button>
      <button onclick={() => { ui.sheet = null; ui.edit = false; ui.standby = true; ui.gallery = true; }}>Standby</button>
      <button onclick={() => (ui.sheet = { kind: "settings" })}>Settings</button>
      <button class="primary" onclick={done}>Done</button>
    </div>
  {/if}
  {#if ui.detail && !ui.edit}{#key ui.detail}<DetailCard id={ui.detail} />{/key}{/if}
  {#if hint && !ui.edit && !ui.detail}
    <button class="hint" onclick={dismissHint}>Press and hold the wallpaper to edit. Hold a tile for more.</button>
  {/if}
  {#if ui.sheet?.kind === "settings"}<SettingsSheet />{/if}
  {#if ui.sheet?.kind === "wallpaper"}<WallpaperSheet />{/if}
  {#if ui.sheet?.kind === "add"}<AddSheet />{/if}
  {#if ui.sheet?.kind === "widget"}{#key ui.sheet.id}<WidgetSheet id={ui.sheet.id} />{/key}{/if}
</div>

<style>
  .host {
    position: relative;
    height: 100%;
    container-type: size;
  }
  .face {
    box-sizing: border-box;
    height: 100%;
    padding: 1.5rem;
    overflow-y: auto;
    scrollbar-width: none;
    -webkit-overflow-scrolling: touch;
  }
  /* A row is always one "rows on screen"-th of the screen, however many widgets there are.
     More widgets than fit make the face scroll; they never squeeze the rows. */
  main {
    display: grid;
    grid-template-columns: repeat(var(--columns), minmax(0, 1fr));
    grid-auto-rows: calc((100cqh - 3rem - (var(--rows) - 1) * 1rem) / var(--rows));
    grid-auto-flow: dense;
    gap: 1rem;
  }
  /* Widgets fill the grid in order, each taking the cells its size needs. */
  .cell {
    position: relative;
    min-width: 0;
    min-height: 0;
    grid-column: span var(--w);
    grid-row: span var(--h);
  }
  .inner {
    width: 100%;
    height: 100%;
    /* a tile measures itself against its own cell, not the screen */
    container-type: size;
  }
  .inner > :global(*) {
    zoom: var(--fit, 1);
  }

  /* Room under the grid while editing, so the bottom row can scroll clear of the edit bar. */
  .face.editing {
    padding-bottom: 5.5rem;
  }

  /* Editing: tiles shiver, show a remove badge, and stop responding as controls. */
  .editing .inner {
    animation: shiver 0.26s ease-in-out infinite alternate;
    pointer-events: none;
  }
  .editing .cell:nth-child(even) .inner {
    animation-direction: alternate-reverse;
    animation-duration: 0.3s;
  }
  .handle {
    position: absolute;
    inset: 0;
    border-radius: var(--radius-tile);
    background: none;
  }
  .handle {
    cursor: grab;
    touch-action: none;
  }
  .lifted {
    z-index: 3;
  }
  .lifted .inner {
    animation: none;
    transform: scale(1.06);
    filter: drop-shadow(0 1.2rem 1.6rem rgba(0, 0, 30, 0.4));
  }
  .hint {
    position: absolute;
    z-index: 3;
    left: 50%;
    bottom: 1rem;
    transform: translateX(-50%);
    min-height: 2.5rem;
    padding: 0 1.1rem;
    border-radius: 0.9rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline), var(--panel-shadow);
    font-size: 0.9375rem;
    font-weight: 600;
    white-space: nowrap;
  }
  /* The corner you drag to resize: a mouse shows the diagonal arrows over it. */
  .grip {
    position: absolute;
    z-index: 3;
    right: -0.35rem;
    bottom: -0.35rem;
    width: 2.75rem;
    height: 2.75rem;
    padding: 0;
    background: none;
    cursor: nwse-resize;
    touch-action: none;
    display: flex;
    align-items: flex-end;
    justify-content: flex-end;
  }
  .grip svg {
    width: 1.15rem;
    height: 1.15rem;
    margin: 0 0.45rem 0.45rem 0;
    fill: none;
    stroke: #fff;
    stroke-width: 3;
    stroke-linecap: round;
    opacity: 0.55;
    filter: drop-shadow(0 0.05rem 0.2rem rgba(0, 0, 30, 0.5));
    transition: transform 140ms ease, opacity 140ms ease;
  }
  .grip:hover svg,
  .grip.active svg {
    transform: scale(1.2);
    opacity: 1;
  }
  .size {
    position: absolute;
    z-index: 3;
    left: 50%;
    top: 50%;
    transform: translate(-50%, -50%);
    padding: 0.35rem 0.8rem;
    border-radius: 0.7rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline);
    font-size: 1rem;
    font-weight: 700;
    font-variant-numeric: tabular-nums;
    pointer-events: none;
  }
  .handle {
    cursor: grab;
  }
  .handle:active {
    cursor: grabbing;
  }
  .handle.chosen {
    box-shadow: 0 0 0 4px #fff;
  }
  .remove {
    position: absolute;
    left: -0.5rem;
    top: -0.5rem;
    width: 2.75rem;
    height: 2.75rem;
    padding: 0;
    background: none;
    display: flex;
    align-items: center;
    justify-content: center;
  }
  .remove :global(svg) {
    box-sizing: content-box;
    width: 0.95rem;
    height: 0.95rem;
    padding: 0.3rem;
    border-radius: 50%;
    background: rgba(72, 72, 78, 0.92);
    color: #fff;
    box-shadow: inset 0 0 0 0.5px rgba(255, 255, 255, 0.25), 0 0.15rem 0.5rem rgba(0, 0, 20, 0.35);
  }
  .toolbar {
    position: absolute;
    z-index: 4;
    left: 50%;
    bottom: 1rem;
    transform: translateX(-50%);
    display: flex;
    gap: 0.25rem;
    padding: 0.35rem;
    border-radius: 1.1rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline), inset 0 1px 0 rgba(255, 255, 255, 0.1), var(--panel-shadow);
  }
  .toolbar button {
    height: 2.5rem;
    padding: 0 1rem;
    border-radius: 0.8rem;
    background: none;
    font-size: 0.9375rem;
    font-weight: 600;
    white-space: nowrap;
    transition: background 160ms ease;
  }
  .toolbar button:hover,
  .toolbar button:active {
    background: var(--fill);
  }
  /* Five buttons don't fit across a phone at full size: tighten them, and let the bar
     scroll sideways as a last resort rather than run off the screen. */
  .toolbar {
    max-width: calc(100% - 1rem);
    box-sizing: border-box;
    overflow-x: auto;
    scrollbar-width: none;
  }
  @media (max-width: 34rem) {
    .toolbar {
      gap: 0.3rem;
      padding: 0.35rem;
    }
    .toolbar button {
      padding: 0 0.6rem;
      font-size: 0.8125rem;
    }
    .toolbar .long {
      display: none;
    }
  }
  .toolbar .primary,
  .toolbar .primary:hover {
    background: var(--accent);
    color: #fff;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.22);
  }
  @keyframes shiver {
    from {
      transform: rotate(-0.55deg);
    }
    to {
      transform: rotate(0.55deg);
    }
  }

  /* Below tablet width the face scrolls instead of fitting: four columns on a folding
     phone opened flat, two on a phone held upright or one half of a folded phone. */
  @container (max-width: 999px) {
    .face {
      padding: max(1rem, env(safe-area-inset-top)) max(1rem, env(safe-area-inset-right))
        max(1rem, env(safe-area-inset-bottom)) max(1rem, env(safe-area-inset-left));
      overflow-y: auto;
      -webkit-overflow-scrolling: touch;
    }
    main {
      grid-template-columns: repeat(4, minmax(0, 1fr));
      grid-auto-rows: 10rem;
      gap: 0.75rem;
    }
    .cell {
      grid-column: auto;
      grid-row: auto;
    }
    .cell.w2 {
      grid-column: span 2;
    }
    .cell.h2 {
      grid-row: span 2;
    }
  }
  @container (max-width: 599px) {
    main {
      grid-template-columns: repeat(2, minmax(0, 1fr));
    }
  }

  /* Short and wide: a phone on its side, a folding phone's cover screen on its side, or
     the flat half of one in clamshell. The tiles run in two rows that scroll sideways. */
  @container (max-height: 460px) and (min-width: 480px) {
    .face {
      overflow: hidden;
    }
    main {
      height: 100%;
      grid-template-columns: none;
      grid-template-rows: repeat(2, minmax(0, 1fr));
      grid-auto-rows: auto;
      grid-auto-columns: 9.5rem;
      grid-auto-flow: column dense;
      overflow-x: auto;
      overflow-y: hidden;
      scrollbar-width: none;
      -webkit-overflow-scrolling: touch;
    }
  }
</style>
