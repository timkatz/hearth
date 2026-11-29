<script lang="ts">
  // Settings shared by the standby faces: their color, what they show, and which paintings Art hangs.
  import { board, saveBoard, standbyTint } from "../lib/board.svelte";
  import { remote } from "../lib/remote.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";
  import { TINTS, tintStyle } from "../lib/wallpapers";

  const FACTS = [
    { id: "weather", name: "Weather" },
    { id: "next", name: "Next event" },
    { id: "inside", name: "Inside temperature" },
    { id: "doors", name: "Doors" },
    { id: "playing", name: "Now playing" },
    { id: "solar", name: "Solar" },
  ];
  const collections = remote<{ id: string; name: string }[]>(() => "/api/art", () => null, 3600_000);

  let standby = $derived(board.layout?.standby);
  let current = $derived(standbyTint());

  function setTint(id: string | undefined) {
    if (!standby) return;
    standby.tint = id;
    void saveBoard();
  }
  function toggle(fact: string) {
    if (!standby) return;
    standby.hide = standby.hide.includes(fact) ? standby.hide.filter((f) => f !== fact) : [...standby.hide, fact];
    void saveBoard();
  }
  function setArt(id: string) {
    if (!standby) return;
    standby.art = id;
    void saveBoard();
  }
</script>

<Sheet title="Customize standby" onclose={() => (ui.sheet = null)}>
  {#if standby}
    <div class="group">
      <span class="label">Color</span>
      <div class="swatches">
        <button class="match" aria-pressed={!standby.tint} onclick={() => setTint(undefined)}>Match Home</button>
        {#each TINTS as tint (tint.id)}
          <button
            class="swatch"
            style={tintStyle(tint)}
            aria-label={tint.name}
            aria-pressed={!!standby.tint && tint.id === current.id}
            onclick={() => setTint(tint.id)}
          ></button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Show on faces</span>
      <div class="facts">
        {#each FACTS as fact (fact.id)}
          <button class="fact" role="switch" aria-checked={!standby.hide.includes(fact.id)} onclick={() => toggle(fact.id)}>
            <span>{fact.name}</span>
            <span class="track"><span class="knob"></span></span>
          </button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Paintings on the Art face</span>
      <div class="segments">
        {#each collections.data ?? [] as collection (collection.id)}
          <button aria-pressed={standby.art === collection.id} onclick={() => setArt(collection.id)}>{collection.name}</button>
        {/each}
      </div>
    </div>
  {/if}
</Sheet>

<style>
  .match {
    height: 3rem;
    padding: 0 1.1rem;
    border-radius: 999px;
    background: rgba(255, 255, 255, 0.12);
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .match[aria-pressed="true"] {
    background: #fff;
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
</style>
