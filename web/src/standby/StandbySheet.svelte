<script lang="ts">
  // One standby face's own settings: its color, typeface, what it shows, and (Art) its paintings.
  // Only what that face can actually change is offered.
  import type { Context } from "../../../shared/layout";
  import { board, faceLook, setFaceOption } from "../lib/board.svelte";
  import { clock } from "../lib/clock.svelte";
  import { remote } from "../lib/remote.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { TINTS, tintStyle } from "../lib/wallpapers";
  import type { StandbyFace } from "./faces";
  import ArtCurator from "./ArtCurator.svelte";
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
  const collections = remote<{ id: string; name: string; playlist?: boolean }[]>(() => "/api/art", () => null, 3600_000);

  let curating = $state(false);
  // straight from the layout, so a playlist made a moment ago is here to choose
  let playlists = $derived(board.layout?.standby.playlists ?? []);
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

  // The editor is the same for every face: its parts are tabs, and tapping a part on the
  // preview opens that part's tab. A face marks its parts with data-part.
  let tabs = $derived([
    ...(face.slots ? ["Widgets"] : []),
    // a choice may belong to the Paintings tab, which the face also has in its own right
    ...new Set([...(face.choices ?? []).map((c) => c.part).filter((part) => part !== "Paintings"), ...(face.art ? ["Paintings"] : [])]),
    ...(face.facts?.length ? ["Shows"] : []),
    ...(face.color ? ["Color"] : []),
    ...(face.font ? ["Typeface"] : []),
  ]);
  let chosenTab = $state<string | null>(null);
  let tab = $derived(chosenTab && tabs.includes(chosenTab) ? chosenTab : tabs[0]);
  let preview = $state<HTMLElement>();
  function tapPreview(event: MouseEvent) {
    const part = (event.target as HTMLElement).closest<HTMLElement>("[data-part]")?.dataset.part;
    if (!part || !tabs.includes(part)) return;
    // on the Widgets face a tap inside the grid picks a slot, which is the Widgets tab
    chosenTab = face.slots && (event.target as HTMLElement).closest("[data-slot]") ? "Widgets" : part;
  }
  // Outline the part being edited. The face redraws every second, so this is reapplied with it.
  $effect(() => {
    void clock.now;
    const current = tab;
    for (const element of preview?.querySelectorAll<HTMLElement>("[data-part]") ?? []) {
      element.classList.toggle("part-chosen", element.dataset.part === current);
    }
  });
</script>

<Sheet title={face.name} onclose={() => (ui.sheet = null)} wide>
  <div class="layout">
    <!-- svelte-ignore a11y_click_events_have_key_events, a11y_no_static_element_interactions -->
    <div class="preview live-preview touch" bind:this={preview} onclick={tapPreview}>
      <div class="full"><FaceView {face} now={clock.now} {context} editing={face.slots && tab === "Widgets" ? editing : undefined} /></div>
    </div>

    <div class="options">
      {#if tabs.length > 1}
        <div class="tabs" role="tablist">
          {#each tabs as name (name)}
            <button role="tab" aria-selected={tab === name} onclick={() => (chosenTab = name)}>{name}</button>
          {/each}
        </div>
      {/if}

      {#if tab === "Widgets" && face.slots}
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

      {#each (face.choices ?? []).filter((c) => c.part === tab) as choice (choice.id)}
        <div class="group">
          <span class="label">{choice.name}</span>
          <div class="segments wrap small">
            {#each choice.values as value (value.id)}
              <button aria-pressed={(look.options[choice.id] ?? choice.initial) === value.id} onclick={() => choose(choice.id, value.id)}>{value.name}</button>
            {/each}
          </div>
        </div>
      {/each}

      {#if tab === "Color" && face.color}
        <div class="group">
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

      {#if tab === "Typeface" && face.font}
        <div class="group">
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

      {#if tab === "Shows" && face.facts?.length}
        <div class="group">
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

      {#if tab === "Paintings" && face.art}
        <!-- Playlists come first: the ones made so far, and the way to make more. -->
        <div class="group">
          <span class="label">Your playlists{playlists.length ? ": tap one to show it" : ""}</span>
          <div class="segments wrap">
            {#each playlists as list (list.id)}
              <button aria-pressed={look.art === `playlist:${list.id}`} disabled={!list.works.length} onclick={() => setFaceOption(face.id, { art: `playlist:${list.id}` })}>{list.name}</button>
            {/each}
            <button class="curate" onclick={() => (curating = true)}>{playlists.length ? "Edit playlists…" : "Make a playlist…"}</button>
          </div>
        </div>
        <div class="group">
          <span class="label">Collections</span>
          <div class="segments wrap">
            {#each (collections.data ?? []).filter((c) => !c.playlist) as collection (collection.id)}
              <button aria-pressed={look.art === collection.id} onclick={() => setFaceOption(face.id, { art: collection.id })}>{collection.name}</button>
            {/each}
          </div>
        </div>
      {/if}

      {#if tabs.length > 1 && preview}
        <span class="hint">Tap a part of the face to edit it.</span>
      {/if}
      {#if nothing}
        <p class="none">This face has a fixed look. There is nothing to change on it yet.</p>
      {/if}
    </div>
  </div>
</Sheet>
{#if curating}<ArtCurator onclose={() => (curating = false)} onchange={() => setTimeout(collections.reload, 600)} />{/if}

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
  /* The face's parts, as tabs. Tapping a part on the preview chooses its tab. */
  .tabs {
    display: flex;
    flex-wrap: wrap;
    gap: 0.35rem;
    padding-bottom: 0.2rem;
  }
  .tabs button {
    height: 2.125rem;
    padding: 0 0.85rem;
    border-radius: 999px;
    background: var(--fill);
    font-size: 0.875rem;
    font-weight: 600;
    transition: background 160ms ease;
  }
  .tabs button[aria-selected="true"] {
    background: var(--accent);
    color: #fff;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.22);
  }
  /* On the preview, every part can be tapped, and the one being edited is outlined. */
  .preview :global([data-part]) {
    cursor: pointer;
  }
  .preview :global(.part-chosen) {
    outline: 0.7cqh solid var(--accent);
    outline-offset: -0.7cqh;
  }
  .preview :global(.part-chosen:not(.sb)) {
    outline-offset: 0.8cqh;
    border-radius: 1.2cqh;
  }
  .kinds {
    display: flex;
    flex-wrap: wrap;
    gap: 0.35rem;
  }
  .kinds button {
    height: 2.125rem;
    padding: 0 0.75rem;
    border-radius: 0.62rem;
    background: var(--fill);
    font-size: 0.875rem;
    font-weight: 600;
    text-transform: capitalize;
    transition: background 160ms ease;
  }
  .kinds button[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
    box-shadow: 0 1px 3px rgba(0, 0, 0, 0.3);
  }
  .hint {
    font-size: 0.8125rem;
    color: var(--label-3);
  }
  .options .segments.wrap.small {
    /* as many across as fit, so six short choices sit on one row */
    grid-template-columns: repeat(auto-fit, minmax(4.4rem, 1fr));
  }
  .match {
    height: 2.5rem;
    padding: 0 0.95rem;
    border-radius: 999px;
    background: var(--fill);
    font-size: 0.875rem;
    font-weight: 600;
  }
  .match[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
  }
  .fonts {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(5.5rem, 1fr));
    gap: 0.5rem;
  }
  .fonts button {
    padding: 0.6rem 0.4rem 0.55rem;
    border-radius: 0.85rem;
    background: var(--fill);
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.15rem;
    font-size: 0.8125rem;
    font-weight: 600;
    color: var(--label-2);
    transition: background 160ms ease;
  }
  .fonts .sample {
    font-size: 1.9rem;
    line-height: 1.1;
    font-weight: 700;
    color: var(--ink);
  }
  .fonts button[aria-pressed="true"] {
    background: var(--fill-selected);
    color: #fff;
    box-shadow: inset 0 0 0 1.5px rgba(255, 255, 255, 0.7);
  }
  .fonts button[aria-pressed="true"] .sample {
    color: #fff;
  }
  .facts {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(13rem, 1fr));
    gap: 0.5rem;
  }
  .fact {
    height: 2.875rem;
    padding: 0 0.9rem;
    border-radius: 0.85rem;
    background: var(--fill);
    display: flex;
    align-items: center;
    justify-content: space-between;
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .track {
    width: 3.1875rem;
    height: 1.9375rem;
    padding: 2px;
    box-sizing: border-box;
    border-radius: 999px;
    background: rgba(120, 120, 128, 0.4);
    transition: background 200ms ease;
  }
  .knob {
    display: block;
    width: 1.6875rem;
    height: 1.6875rem;
    border-radius: 50%;
    background: #fff;
    box-shadow: 0 2px 5px rgba(0, 0, 0, 0.3);
    transition: transform 220ms var(--ease-out);
  }
  .fact[aria-checked="true"] .track {
    background: #30d158;
  }
  .fact[aria-checked="true"] .knob {
    transform: translateX(1.25rem);
  }
  /* Collection names are long: let them wrap onto rows instead of running off the sheet. */
  .options .segments.wrap {
    grid-auto-flow: row;
    grid-auto-columns: auto;
    grid-template-columns: repeat(auto-fill, minmax(9rem, 1fr));
  }
  .none {
    margin: 0;
    color: var(--ink-2);
    font-size: 1rem;
  }
  .options .segments .curate {
    color: var(--accent, #0a84ff);
    filter: brightness(1.35);
  }
</style>
