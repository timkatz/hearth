<script lang="ts">
  // Settings for this screen: when standby starts, how dense the grid is, and what it is connected to.
  import { board, saveBoard } from "../lib/board.svelte";
  import { home } from "../lib/home.svelte";
  import IcloudSettings from "./IcloudSettings.svelte";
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
  const ROWS = [2, 3, 4, 5];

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
      <span class="label">Show the standby clock after</span>
      <div class="segments">
        {#each IDLE as option (option.seconds)}
          <button aria-pressed={layout.standby.idleSeconds === option.seconds} onclick={() => change(() => (layout!.standby.idleSeconds = option.seconds))}>
            {option.name}
          </button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Tiles across</span>
      <div class="segments">
        {#each COLUMNS as n (n)}
          <button aria-pressed={face.columns === n} onclick={() => change(() => (face!.columns = n))}>{n}</button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Rows on screen</span>
      <div class="segments">
        {#each ROWS as n (n)}
          <button aria-pressed={face.rows === n} onclick={() => change(() => (face!.rows = n))}>{n}</button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Glass</span>
      <div class="segments">
        {#each GLASS as option (option.id)}
          <button aria-pressed={face.glass === option.id} onclick={() => change(() => (face!.glass = option.id))}>{option.name}</button>
        {/each}
      </div>
    </div>

    <div class="group">
      <span class="label">Appearance</span>
      <div class="row">
        <button class="plain" onclick={() => (ui.sheet = { kind: "wallpaper" })}>Wallpaper</button>
        <button class="plain" onclick={() => { ui.sheet = null; ui.edit = false; ui.standby = true; ui.gallery = true; }}>Standby faces</button>
      </div>
    </div>

    <div class="group">
      <span class="label">Home Assistant</span>
      <p class="status">
        <span class="dot" class:ok={home.connected}></span>
        {home.connected ? (home.mode === "live" ? "Connected" : "Connected to the built-in sample home") : "Not connected"}
        · following {entityCount} {entityCount === 1 ? "device" : "devices"}
      </p>
    </div>
    <WeatherSettings />
    <IcloudSettings />
  {/if}
</Sheet>

<style>
  .status {
    margin: 0;
    display: flex;
    align-items: center;
    gap: 0.5rem;
    font-size: 1rem;
    font-weight: 500;
  }
  .dot {
    width: 0.7rem;
    height: 0.7rem;
    border-radius: 50%;
    background: #ff453a;
  }
  .dot.ok {
    background: #30d158;
  }
</style>
