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
  let nothing = $derived(!face.color && !face.font && !face.facts?.length && !face.art && !face.slots && !face.choices?.length);

  let slots = $derived(face.slots ? face.slots.defaults.map((fallback, i) => look.slots?.[i] ?? fallback) : []);
  let selected = $state<number | null>(0);
  function setSlot(index: number, kind: string) {
    setFaceOption(face.id, { slots: slots.map((current, i) => (i === index ? kind : current)) });
  }
  // Handed to the face so its slots can be tapped and dragged right on the preview.
  const editing = {
    get selected() {
      return selected;
    },
    select: (slot: number) => (selected = slot),
    swap(from: number, to: number) {
      const next = [...slots];
      [next[from], next[to]] = [next[to]!, next[from]!];
      setFaceOption(face.id, { slots: next });
      selected = to;
    },
  };
  const CLOCKS = SLOT_KINDS.filter((k) => k.name.startsWith("Clock"));
  const OTHERS = SLOT_KINDS.filter((k) => !k.name.startsWith("Clock"));
  function choose(choice: string, value: string) {
    setFaceOption(face.id, { options: { ...look.options, [choice]: value } });
  }

  function toggle(fact: string) {
    const hide = look.hide.includes(fact) ? look.hide.filter((f) => f !== fact) : [...look.hide, fact];
    setFaceOption(face.id, { hide });
  }
</script>

<Sheet title={face.name} onclose={() => (ui.sheet = null)} wide>
  <div class="layout">
    <div class="preview live-preview" class:touch={!!face.slots}><div class="full"><FaceView {face} now={clock.now} {context} editing={face.slots ? editing : undefined} /></div></div>

    <div class="options">
      {#if face.slots}
        <div class="group">
          <span class="label">{selected === null ? "Widgets" : face.slots.names[selected]}</span>
          <div class="kinds">
            {#each CLOCKS as kind (kind.id)}
              <button disabled={selected === null} aria-pressed={selected !== null && slots[selected] === kind.id} onclick={() => selected !== null && setSlot(selected, kind.id)}>
                {kind.name.replace("Clock: ", "")}
              </button>
            {/each}
          </div>
          <div class="kinds">
            {#each OTHERS as kind (kind.id)}
              <button disabled={selected === null} aria-pressed={selected !== null && slots[selected] === kind.id} onclick={() => selected !== null && setSlot(selected, kind.id)}>
                {kind.name}
              </button>
            {/each}
          </div>
          <span class="hint">Tap a slot on the face to change it. Drag one onto another to swap them.</span>
        </div>
      {/if}

      {#each face.choices ?? [] as choice (choice.id)}
        <div class="group">
          <span class="label">{choice.name}</span>
          <div class="segments wrap small">
            {#each choice.values as value (value.id)}
              <button aria-pressed={(look.options[choice.id] ?? choice.initial) === value.id} onclick={() => choose(choice.id, value.id)}>{value.name}</button>
            {/each}
          </div>
        </div>
      {/each}

      {#if face.color}
        <div class="group">
          <span class="label">Color</span>
          <div class="swatches">
            <button class="match" aria-pressed={!look.own.tint} onclick={() => setFaceOption(face.id, { tint: null })}>{face.ownPalette ? "Original" : "Match Home"}</button>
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
    width: 38cqw;
    height: 38cqh;
    border-radius: 1.1rem;
    overflow: clip;
    box-shadow: 0 0 0 1px rgba(255, 255, 255, 0.16);
    background: #000;
  }
  .full {
    width: 100cqw;
    height: 100cqh;
    transform: scale(0.38);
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
  .preview.touch .full {
    pointer-events: auto;
  }
  .kinds {
    display: flex;
    flex-wrap: wrap;
    gap: 0.35rem;
  }
  .kinds button {
    height: 2.25rem;
    padding: 0 0.75rem;
    border-radius: 0.65rem;
    background: rgba(255, 255, 255, 0.1);
    font-size: 0.875rem;
    font-weight: 600;
    text-transform: capitalize;
  }
  .kinds button[aria-pressed="true"] {
    background: #fff;
    color: #1c1c1e;
  }
  .hint {
    font-size: 0.8125rem;
    color: rgba(255, 255, 255, 0.55);
  }
  .segments.wrap.small {
    grid-template-columns: repeat(auto-fill, minmax(6rem, 1fr));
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
