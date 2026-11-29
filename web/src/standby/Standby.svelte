<script lang="ts">
  // The screensaver. Tap to leave, swipe to change face, press and hold to open the gallery.
  import type { Context } from "../../../shared/layout";
  import { clock } from "../lib/clock.svelte";
  import { hold } from "../lib/hold";
  import { ui } from "../lib/ui.svelte";
  import FaceView from "./FaceView.svelte";
  import { artNav } from "./artNav.svelte";
  import { standbyFaces } from "./faces";
  import StandbySheet from "./StandbySheet.svelte";

  let {
    context,
    active,
    onselect,
    onexit,
  }: { context: Context; active: string; onselect: (id: string) => void; onexit: () => void } = $props();

  const SWIPE_PX = 60;
  let index = $derived(Math.max(0, standbyFaces.findIndex((f) => f.id === active)));
  let face = $derived(standbyFaces[index]!);

  // Nudge the whole face a few pixels each minute so nothing burns into the panel.
  let minute = $derived(clock.now.getMinutes());
  let shiftX = $derived(((minute * 7) % 9) - 4);
  let shiftY = $derived(((minute * 5) % 7) - 3);

  // Each time standby opens, say briefly how to change it.
  const CAPTION_MS = 5000;
  let caption = $state(true);
  $effect(() => {
    const timer = setTimeout(() => (caption = false), CAPTION_MS);
    return () => clearTimeout(timer);
  });

  let startX = 0;
  let startY = 0;
  let swiped = false;

  function step(by: number) {
    const next = standbyFaces[(index + by + standbyFaces.length) % standbyFaces.length]!;
    onselect(next.id);
  }

  function pointerdown(event: PointerEvent) {
    startX = event.clientX;
    startY = event.clientY;
    swiped = false;
  }

  function pointerup(event: PointerEvent) {
    const dx = event.clientX - startX;
    const dy = event.clientY - startY;
    // Up or down on the Art face turns to the next or previous painting.
    if (face.id === "art" && Math.abs(dy) >= SWIPE_PX && Math.abs(dy) > Math.abs(dx)) {
      swiped = true;
      artNav.offset += dy < 0 ? 1 : -1;
      return;
    }
    if (Math.abs(dx) < SWIPE_PX) return;
    swiped = true;
    step(dx < 0 ? 1 : -1);
  }

  // In the gallery the face in use leads, as it was when the gallery opened, so picking
  // another doesn't shuffle the row under your finger.
  let lead = $state<string | null>(null);
  $effect(() => {
    if (ui.gallery) lead ??= active;
    else lead = null;
  });
  let ordered = $derived([...standbyFaces].sort((a, b) => Number(b.id === (lead ?? active)) - Number(a.id === (lead ?? active))));

  // Arrow keys: on the Art face they turn through the paintings; elsewhere left and right
  // change the face.
  function arrows(event: KeyboardEvent) {
    if (ui.gallery || ui.sheet) return;
    const forward = event.key === "ArrowRight" || event.key === "ArrowDown";
    const back = event.key === "ArrowLeft" || event.key === "ArrowUp";
    if (!forward && !back) return;
    event.preventDefault();
    if (face.id === "art") artNav.offset += forward ? 1 : -1;
    else if (event.key === "ArrowRight" || event.key === "ArrowLeft") step(forward ? 1 : -1);
  }

  function pick(id: string) {
    onselect(id);
    ui.gallery = false;
  }
</script>

<svelte:window onkeydown={arrows} />

<div class="frame">
{#if ui.gallery}
  <div class="gallery">
    <header>
      <h1>Standby faces</h1>
      <button class="done" onclick={() => (ui.gallery = false)}>Done</button>
    </header>
    <div class="strip">
      {#each ordered as option (option.id)}
        <div class="card" class:current={option.id === active}>
          <button class="preview" aria-label="Use the {option.name} face" aria-pressed={option.id === active} onclick={() => pick(option.id)}>
            <span class="full"><FaceView face={option} now={clock.now} {context} /></span>
          </button>
          <span class="name">{option.name}{#if option.id === active}<span class="badge">Current</span>{/if}</span>
          <button class="quiet" onclick={() => (ui.sheet = { kind: "standby", face: option.id })}>Customize</button>
        </div>
      {/each}
    </div>
  </div>
{:else}
  <div
    class="standby"
    role="button"
    tabindex="0"
    aria-label="Standby clock: {face.name}. Tap to return, hold for more faces."
    onpointerdown={pointerdown}
    onpointerup={pointerup}
    onkeydown={(event) => event.key === "Enter" && onexit()}
    use:hold={{ ms: 550, onhold: () => (ui.gallery = true), ontap: () => !swiped && onexit() }}
  >
    <div class="shift" style:transform="translate({shiftX}px, {shiftY}px)">
      <FaceView {face} now={clock.now} {context} />
    </div>
    {#if caption}<div class="caption">{face.id === "art" ? "Swipe up or down, or use the arrow keys, for another painting · " : ""}Swipe for another face · Hold for all faces · Tap to go back</div>{/if}
  </div>
{/if}
{#if ui.sheet?.kind === "standby"}<StandbySheet face={standbyFaces.find((f) => f.id === (ui.sheet?.kind === "standby" ? ui.sheet.face : undefined)) ?? face} {context} />{/if}
</div>

<style>
  .frame,
  .standby,
  .shift {
    width: 100%;
    height: 100%;
  }
  .frame,
  .shift,
  .full {
    container-type: size;
  }
  .frame {
    position: relative;
  }
  .quiet {
    height: 2.25rem;
    padding: 0 0.95rem;
    border-radius: var(--r-control);
    background: var(--fill);
    font-size: 0.875rem;
    font-weight: 600;
  }
  .caption {
    position: absolute;
    left: 50%;
    bottom: 1rem;
    transform: translateX(-50%);
    box-sizing: border-box;
    max-width: calc(100% - 2rem);
    padding: 0.5rem 1rem;
    border-radius: 0.85rem;
    background: var(--material);
    backdrop-filter: var(--material-blur);
    -webkit-backdrop-filter: var(--material-blur);
    box-shadow: inset 0 0 0 1px var(--hairline);
    font-size: 0.875rem;
    font-weight: 600;
    text-align: center;
    pointer-events: none;
    animation: fade-in 400ms ease-out;
  }
  .standby {
    position: relative;
    background: #000;
    overflow: hidden;
    touch-action: none;
  }
  .gallery {
    box-sizing: border-box;
    height: 100%;
    padding: 2rem 0;
    display: flex;
    flex-direction: column;
    gap: 1.5rem;
    background: radial-gradient(120% 90% at 50% 0%, #17181f 0%, #07070a 70%);
  }
  header {
    display: flex;
    justify-content: space-between;
    align-items: center;
    padding: 0 max(2.5rem, env(safe-area-inset-left));
  }
  h1 {
    margin: 0;
    font-size: 1.625rem;
    font-weight: 700;
    letter-spacing: -0.02em;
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
  .strip {
    flex: 1;
    display: flex;
    align-items: center;
    gap: 1.5rem;
    padding: 0 max(2.5rem, env(safe-area-inset-left));
    overflow-x: auto;
    scroll-snap-type: x mandatory;
    scrollbar-width: none;
  }
  .card {
    flex-shrink: 0;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.7rem;
    scroll-snap-align: center;
  }
  /* A live, scaled-down copy of the face: full-screen size inside, shrunk to 46%. */
  .preview {
    display: block;
    padding: 0;
    background: none;
    width: 46cqw;
    height: 44cqh;
    border-radius: 1.4rem;
    overflow: clip;
    box-shadow: 0 0 0 1px rgba(255, 255, 255, 0.14);
  }
  .card.current .preview {
    box-shadow: 0 0 0 3px #07070a, 0 0 0 5.5px var(--accent), 0 1.5rem 3rem -1rem rgba(0, 0, 0, 0.7);
  }
  .full {
    display: block;
    width: 100cqw;
    height: 100cqh;
    transform: scale(0.46, 0.44);
    transform-origin: 0 0;
    pointer-events: none;
  }
  .name {
    font-size: 1.1rem;
    font-weight: 600;
    display: flex;
    align-items: center;
    gap: 0.5rem;
  }
  .badge {
    padding: 0.15rem 0.55rem;
    border-radius: 0.45rem;
    background: var(--accent);
    font-size: 0.6875rem;
    font-weight: 700;
    letter-spacing: 0.02em;
    text-transform: uppercase;
  }
</style>
