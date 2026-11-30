<script lang="ts">
  // Fit a photograph to a circle: drag it about, and make it larger or smaller, until the
  // part wanted is inside. What is inside the circle becomes the picture.
  let { file, onuse, oncancel }: { file: File; onuse: (picture: Blob) => void; oncancel: () => void } = $props();

  const VIEW = 260; // the circle, in CSS pixels
  const OUT = 640; // the picture made from it, in pixels
  let image = $state<HTMLImageElement>();
  let source = $derived(URL.createObjectURL(file));
  let natural = $state({ w: 1, h: 1 });
  let zoom = $state(1); // 1 = the photograph just covers the circle
  let at = $state({ x: 0, y: 0 }); // how far its middle is from the circle's, in CSS pixels
  let busy = $state(false);

  // the photograph's size on screen, and how far it may be moved before an edge shows
  let cover = $derived(VIEW / Math.min(natural.w, natural.h));
  let shown = $derived({ w: natural.w * cover * zoom, h: natural.h * cover * zoom });
  const hold = (value: number, size: number) => Math.max(-(size - VIEW) / 2, Math.min((size - VIEW) / 2, value));
  // where it is drawn: where it was dragged to, kept from showing an edge at this size
  let placed = $derived({ x: hold(at.x, shown.w), y: hold(at.y, shown.h) });

  function loaded() {
    if (image) natural = { w: image.naturalWidth, h: image.naturalHeight };
  }

  let from: { x: number; y: number; ax: number; ay: number } | null = null;
  function down(event: PointerEvent) {
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
    from = { x: event.clientX, y: event.clientY, ax: placed.x, ay: placed.y };
  }
  function move(event: PointerEvent) {
    if (!from) return;
    at = { x: hold(from.ax + event.clientX - from.x, shown.w), y: hold(from.ay + event.clientY - from.y, shown.h) };
  }
  function wheel(event: WheelEvent) {
    event.preventDefault();
    zoom = Math.max(1, Math.min(4, zoom * (event.deltaY < 0 ? 1.06 : 0.94)));
  }

  async function use() {
    if (!image) return;
    busy = true;
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = OUT;
    // the square of the photograph that sits under the circle's bounding square
    const scale = cover * zoom; // CSS pixels per photograph pixel
    const side = VIEW / scale;
    const left = natural.w / 2 - placed.x / scale - side / 2;
    const top = natural.h / 2 - placed.y / scale - side / 2;
    canvas.getContext("2d")?.drawImage(image, left, top, side, side, 0, 0, OUT, OUT);
    const picture = await new Promise<Blob | null>((resolve) => canvas.toBlob(resolve, "image/jpeg", 0.9));
    busy = false;
    if (picture) onuse(picture);
  }
</script>

<div class="crop">
  <!-- svelte-ignore a11y_no_static_element_interactions -->
  <div class="stage" style:--view="{VIEW}px" onpointerdown={down} onpointermove={move} onpointerup={() => (from = null)} onpointercancel={() => (from = null)} onwheel={wheel}>
    <img bind:this={image} src={source} alt="" draggable="false" onload={loaded} style:width="{shown.w}px" style:height="{shown.h}px" style:transform="translate(calc(-50% + {placed.x}px), calc(-50% + {placed.y}px))" />
    <span class="ring"></span>
  </div>
  <label class="zoom">
    <span>Size</span>
    <input type="range" min="1" max="4" step="0.01" bind:value={zoom} aria-label="Size of the photograph" />
  </label>
  <p>Drag to position. The circle is what gets kept.</p>
  <div class="buttons">
    <button class="plain" onclick={oncancel}>Cancel</button>
    <button class="plain use" disabled={busy} onclick={use}>Use this picture</button>
  </div>
</div>

<style>
  .crop {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.8rem;
    padding: 0.5rem 0;
  }
  .stage {
    position: relative;
    width: calc(var(--view) + 3rem);
    height: calc(var(--view) + 3rem);
    max-width: 100%;
    overflow: hidden;
    border-radius: 1.2rem;
    background: #0c0c10;
    touch-action: none;
    cursor: grab;
    user-select: none;
    -webkit-user-select: none;
  }
  .stage:active {
    cursor: grabbing;
  }
  img {
    position: absolute;
    left: 50%;
    top: 50%;
    max-width: none;
    pointer-events: none;
  }
  /* everything outside the circle is dimmed, so what will be kept is plain */
  .ring {
    position: absolute;
    left: 50%;
    top: 50%;
    width: var(--view);
    height: var(--view);
    transform: translate(-50%, -50%);
    border-radius: 50%;
    box-shadow: 0 0 0 100vmax rgba(8, 8, 12, 0.72), inset 0 0 0 2px rgba(255, 255, 255, 0.9);
    pointer-events: none;
  }
  .zoom {
    display: flex;
    align-items: center;
    gap: 0.8rem;
    width: min(100%, 20rem);
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    font-size: 0.8125rem;
    font-weight: 600;
  }
  .zoom input {
    flex: 1;
    accent-color: var(--accent, #0a84ff);
  }
  p {
    margin: 0;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    font-size: 0.8125rem;
    line-height: 1.35;
    max-width: 22rem;
    text-align: center;
  }
  .buttons {
    display: flex;
    gap: 0.6rem;
  }
  .plain {
    flex: none;
    min-width: 8rem;
    min-height: 2.875rem;
    padding: 0 1.25rem;
    border-radius: var(--r-control, 0.85rem);
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-size: 0.9375rem;
    font-weight: 600;
    white-space: nowrap;
  }
  .crop .plain.use {
    background: var(--accent, #0a84ff);
    color: #fff;
  }
  .use:disabled {
    opacity: 0.5;
  }
</style>
