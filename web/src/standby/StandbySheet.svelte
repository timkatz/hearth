<script lang="ts">
  // One standby face's own settings: its color, typeface, what it shows, and (Art) its paintings.
  // Only what that face can actually change is offered.
  import type { Context } from "../../../shared/layout";
  import { faceLook, setFaceOption } from "../lib/board.svelte";
  import { clock } from "../lib/clock.svelte";
  import { remote } from "../lib/remote.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { TINTS, tintStyle } from "../lib/wallpapers";
  import type { StandbyFace } from "./faces";
  import FaceView from "./FaceView.svelte";
  import { FACE_FONTS } from "./fonts";
  import { SLOT_KINDS } from "./slots";

  let { face, context }: { face: StandbyFace; context: Context } = $props();

  const FACT_NAMES: Record<string, string> = {
    weather: "Weather",
    next: "Next event",
    inside: "Inside temperature",
    doors: "Doors",
    playing: "Now playing",
    solar: "Solar",
  };
  const collections = remote<{ id: string; name: string }[]>(() => "/api/art", () => null, 3600_000);

  let look = $derived(faceLook(face.id));
  let nothing = $derived(!face.color && !face.font && !face.facts?.length && !face.art && !face.slots);

  let slots = $derived(face.slots ? face.slots.defaults.map((fallback, i) => look.slots?.[i] ?? fallback) : []);
  function setSlot(index: number, kind: string) {
    setFaceOption(face.id, { slots: slots.map((current, i) => (i === index ? kind : current)) });
  }

  function toggle(fact: string) {
    const hide = look.hide.includes(fact) ? look.hide.filter((f) => f !== fact) : [...look.hide, fact];
    setFaceOption(face.id, { hide });
  }
</script>

<Sheet title={face.name} onclose={() => (ui.sheet = null)}>
  <div class="layout">
    <div class="preview"><div class="full"><FaceView {face} now={clock.now} {context} /></div></div>

    <div class="options">
      {#if face.slots}
        <div class="group">
          <span class="label">Widgets</span>
          <div class="slots">
            {#each face.slots.names as name, i (i)}
              <label>
                <span>{name}</span>
                <select value={slots[i]} onchange={(event) => setSlot(i, event.currentTarget.value)}>
                  {#each SLOT_KINDS as kind (kind.id)}<option value={kind.id}>{kind.name}</option>{/each}
                </select>
              </label>
            {/each}
          </div>
        </div>
      {/if}

      {#if face.color}
        <div class="group">
          <span class="label">Color</span>
          <div class="swatches">
            <button class="match" aria-pressed={!look.own.tint} onclick={() => setFaceOption(face.id, { tint: null })}>Match Home</button>
            {#each TINTS as tint (tint.id)}
              <button
                class="swatch"
                style={tintStyle(tint)}
                aria-label={tint.name}
                aria-pressed={look.own.tint === tint.id}
                onclick={() => setFaceOption(face.id, { tint: tint.id })}
              ></button>
            {/each}
          </div>
        </div>
      {/if}

      {#if face.font}
        <div class="group">
          <span class="label">Typeface</span>
          <div class="fonts">
            <button aria-pressed={!look.own.font} onclick={() => setFaceOption(face.id, { font: null })}>
              <span class="sample">12</span>Original
            </button>
            {#each FACE_FONTS as font (font.id)}
              <button aria-pressed={look.own.font === font.id} onclick={() => setFaceOption(face.id, { font: font.id })}>
                <span class="sample" style:font-family={font.stack}>12</span>{font.name}
              </button>
            {/each}
          </div>
        </div>
      {/if}

      {#if face.facts?.length}
        <div class="group">
          <span class="label">Shows</span>
          <div class="facts">
            {#each face.facts as fact (fact)}
              <button class="fact" role="switch" aria-checked={!look.hide.includes(fact)} onclick={() => toggle(fact)}>
                <span>{FACT_NAMES[fact]}</span>
                <span class="track"><span class="knob"></span></span>
              </button>
            {/each}
          </div>
        </div>
      {/if}

      {#if face.art}
        <div class="group">
          <span class="label">Paintings</span>
          <div class="segments wrap">
            {#each collections.data ?? [] as collection (collection.id)}
              <button aria-pressed={look.art === collection.id} onclick={() => setFaceOption(face.id, { art: collection.id })}>{collection.name}</button>
            {/each}
          </div>
        </div>
      {/if}

      {#if nothing}
        <p class="none">This face has a fixed look. There is nothing to change on it yet.</p>
      {/if}
    </div>
  </div>
</Sheet>

<style>
  /* The face itself, live, beside its options, so every change is seen as it is made. */
  .layout {
    display: flex;
    gap: 1.5rem;
    align-items: flex-start;
  }
  .preview {
    flex-shrink: 0;
    position: sticky;
    top: 0;
    width: 30cqw;
    height: 30cqh;
    border-radius: 1.1rem;
    overflow: hidden;
    box-shadow: 0 0 0 1px rgba(255, 255, 255, 0.16);
    background: #000;
  }
  .full {
    width: 100cqw;
    height: 100cqh;
    transform: scale(0.3);
    transform-origin: 0 0;
    container-type: size;
    pointer-events: none;
  }
  .options {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
    gap: 1.1rem;
  }
  @container (max-width: 44rem) {
    .layout {
      flex-direction: column;
      align-items: stretch;
    }
    .preview {
      position: static;
      align-self: center;
      width: 60cqw;
      height: 26cqh;
    }
    .full {
      transform: scale(0.6, 0.26);
    }
  }
  /* Laid out like the face: two across, two down. */
  .slots {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 0.5rem;
  }
  .slots label {
    display: flex;
    flex-direction: column;
    gap: 0.25rem;
    font-size: 0.8125rem;
    font-weight: 600;
    color: var(--ink-2);
  }
  .slots select {
    width: 100%;
  }
  .match {
    height: 3rem;
    padding: 0 1.1rem;
    border-radius: 0.8rem;
    background: rgba(255, 255, 255, 0.12);
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .match[aria-pressed="true"] {
    background: #fff;
    color: #1c1c1e;
  }
  .fonts {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(5.5rem, 1fr));
    gap: 0.5rem;
  }
  .fonts button {
    padding: 0.6rem 0.4rem 0.55rem;
    border-radius: 0.9rem;
    background: rgba(255, 255, 255, 0.1);
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.15rem;
    font-size: 0.8125rem;
    font-weight: 600;
    color: var(--ink-2);
  }
  .fonts .sample {
    font-size: 1.9rem;
    line-height: 1.1;
    font-weight: 700;
    color: var(--ink);
  }
  .fonts button[aria-pressed="true"] {
    background: #fff;
    color: #55555c;
  }
  .fonts button[aria-pressed="true"] .sample {
    color: #1c1c1e;
  }
  .facts {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(13rem, 1fr));
    gap: 0.5rem;
  }
  .fact {
    height: 2.9rem;
    padding: 0 0.9rem;
    border-radius: 0.9rem;
    background: rgba(255, 255, 255, 0.1);
    display: flex;
    align-items: center;
    justify-content: space-between;
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .track {
    width: 2.9rem;
    height: 1.75rem;
    padding: 0.15rem;
    box-sizing: border-box;
    border-radius: 999px;
    background: rgba(255, 255, 255, 0.22);
    transition: background 180ms ease;
  }
  .knob {
    display: block;
    width: 1.45rem;
    height: 1.45rem;
    border-radius: 50%;
    background: #fff;
    transition: transform 180ms ease;
  }
  .fact[aria-checked="true"] .track {
    background: #30d158;
  }
  .fact[aria-checked="true"] .knob {
    transform: translateX(1.15rem);
  }
  /* Collection names are long: let them wrap onto rows instead of running off the sheet. */
  .segments.wrap {
    grid-auto-flow: row;
    grid-template-columns: repeat(auto-fill, minmax(9rem, 1fr));
  }
  .none {
    margin: 0;
    color: var(--ink-2);
    font-size: 1rem;
  }
</style>
