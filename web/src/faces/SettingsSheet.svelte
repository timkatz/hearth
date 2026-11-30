<script lang="ts">
  import { clockStyle } from "../lib/format";
  // Settings for this screen: when standby starts, how dense the grid is, and what it is connected to.
  import { board, saveBoard } from "../lib/board.svelte";
  import { home } from "../lib/home.svelte";
  import IcloudSettings from "./IcloudSettings.svelte";
  import ProfileSettings from "./ProfileSettings.svelte";
  import WeatherSettings from "./WeatherSettings.svelte";
  import Sheet from "../lib/Sheet.svelte";
  import { ui } from "../lib/ui.svelte";

  const IDLE = [
    { name: "Never", seconds: 0 },
    { name: "30 sec", seconds: 30 },
    { name: "1 min", seconds: 60 },
    { name: "5 min", seconds: 300 },
    { name: "15 min", seconds: 900 },
  ];
  const COLUMNS = [4, 5, 6, 7];
  const ROWS = [2, 3, 4, 5, 6];

  let layout = $derived(board.layout);
  let face = $derived(layout?.faces[0]);
  let entityCount = $derived(Object.keys(home.entities).length);

  function change(apply: () => void) {
    apply();
    void saveBoard();
  }
  const GLASS = [
    { id: "clear", name: "Clear" },
    { id: "standard", name: "Standard" },
    { id: "frosted", name: "Frosted" },
    { id: "dark", name: "Dark" },
  ] as const;
</script>

<Sheet title="Settings" onclose={() => (ui.sheet = null)}>
  {#if layout && face}
    <div class="group">
      <span class="label">Profile</span>
      <div class="section padded"><ProfileSettings /></div>
    </div>
    <div class="group">
      <span class="label">Standby</span>
      <div class="section">
        <div class="item">
          <span>Starts after</span>
          <div class="segments">
            {#each IDLE as option (option.seconds)}
              <button aria-pressed={layout.standby.idleSeconds === option.seconds} onclick={() => change(() => (layout!.standby.idleSeconds = option.seconds))}>
                {option.name}
              </button>
            {/each}
          </div>
        </div>
        <button class="item nav" onclick={() => { ui.sheet = null; ui.edit = false; ui.standby = true; ui.gallery = true; }}>
          <span>Faces</span><span class="go">Choose and customize<i></i></span>
        </button>
      </div>
    </div>

    <div class="group">
      <span class="label">Home screen</span>
      <div class="section">
        <div class="item">
          <span>Tiles across</span>
          <div class="segments">
            {#each COLUMNS as n (n)}
              <button aria-pressed={face.columns === n} onclick={() => change(() => (face!.columns = n))}>{n}</button>
            {/each}
          </div>
        </div>
        <div class="item">
          <span>Rows on screen</span>
          <div class="segments">
            {#each ROWS as n (n)}
              <!-- fewer rows than the tiles fill can't be shown: the screen always fits them all -->
              <button aria-pressed={Math.max(face.rows, ui.rowsNeeded) === n} disabled={n < ui.rowsNeeded} onclick={() => change(() => (face!.rows = n))}>{n}</button>
            {/each}
          </div>
        </div>
        {#if ui.rowsNeeded > 2}
          <p class="hint">Your tiles fill {ui.rowsNeeded} rows, and the screen always shows them all. More rows makes every tile shorter; for fewer, remove or shrink some tiles.</p>
        {/if}
        <div class="item">
          <span>Glass</span>
          <div class="segments">
            {#each GLASS as option (option.id)}
              <button aria-pressed={face.glass === option.id} onclick={() => change(() => (face!.glass = option.id))}>{option.name}</button>
            {/each}
          </div>
        </div>
        <div class="item">
          <span>Clock</span>
          <div class="segments">
            <button aria-pressed={!layout.clock24} onclick={() => change(() => { layout!.clock24 = false; clockStyle.hour24 = false; })}>12-hour</button>
            <button aria-pressed={layout.clock24} onclick={() => change(() => { layout!.clock24 = true; clockStyle.hour24 = true; })}>24-hour</button>
          </div>
        </div>
        <button class="item nav" onclick={() => (ui.sheet = { kind: "wallpaper" })}>
          <span>Wallpaper</span><span class="go">Color and pattern<i></i></span>
        </button>
      </div>
    </div>

    <div class="group">
      <span class="label">Home Assistant</span>
      <div class="section">
        <div class="item">
          <span class="status"><span class="dot" class:ok={home.connected}></span>{home.connected ? (home.mode === "live" ? "Connected" : "Sample home") : "Not connected"}</span>
          <span class="value">{entityCount} {entityCount === 1 ? "device" : "devices"} on this screen</span>
        </div>
      </div>
    </div>

    <div class="section padded"><WeatherSettings /></div>
    <div class="section padded"><IcloudSettings /></div>
  {/if}
</Sheet>

<style>
  /* Settings are grouped the way a phone's are: a short heading, then a rounded block of
     rows, each a name on the left and its control on the right. */
  .section {
    container-type: inline-size;
    border-radius: 1rem;
    background: rgba(120, 120, 128, 0.14);
    box-shadow: inset 0 0 0 0.5px rgba(255, 255, 255, 0.06);
    overflow: hidden;
    /* The sheet is a flex column that scrolls; without this, a block that clips its
       overflow is squeezed to a sliver once the settings are taller than the sheet. */
    flex-shrink: 0;
  }
  .section.padded {
    padding: 0.85rem 0.95rem 0.95rem;
  }
  .item {
    box-sizing: border-box;
    width: 100%;
    min-height: 3.25rem;
    padding: 0.5rem 0.6rem 0.5rem 0.95rem;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 1rem;
    background: none;
    text-align: left;
    font-size: 1rem;
    font-weight: 500;
  }
  .item + .item {
    box-shadow: inset 0 0.5px 0 rgba(255, 255, 255, 0.1);
  }
  .item .segments {
    flex: 0 1 62%;
    min-width: 0;
  }
  .item.nav {
    padding-right: 0.95rem;
    transition: background 160ms ease;
  }
  .item.nav:active {
    background: rgba(120, 120, 128, 0.2);
  }
  .go,
  .value {
    display: flex;
    align-items: center;
    gap: 0.5rem;
    font-size: 0.9375rem;
    font-weight: 400;
    color: var(--label-2);
  }
  /* a chevron */
  .go i {
    width: 0.5rem;
    height: 0.5rem;
    border-right: 2px solid var(--label-3);
    border-top: 2px solid var(--label-3);
    transform: rotate(45deg);
  }
  .status {
    display: flex;
    align-items: center;
    gap: 0.55rem;
  }
  .dot {
    width: 0.6rem;
    height: 0.6rem;
    border-radius: 50%;
    background: #ff453a;
    box-shadow: 0 0 0 3px rgba(255, 69, 58, 0.18);
  }
  .dot.ok {
    background: #30d158;
    box-shadow: 0 0 0 3px rgba(48, 209, 88, 0.18);
  }
  /* Narrow: the control drops under its name. */
  @container (max-width: 30rem) {
    .item:not(.nav) {
      flex-direction: column;
      align-items: stretch;
      gap: 0.45rem;
      padding: 0.7rem 0.75rem;
    }
    .item .segments {
      flex: none;
    }
  }
  .hint {
    margin: 0;
    padding: 0 1rem 0.85rem;
    font-size: 0.875rem;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
  }
  .segments button:disabled {
    opacity: 0.3;
  }
</style>
