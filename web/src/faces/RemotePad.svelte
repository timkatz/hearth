<script lang="ts">
  // The remote for a television, after the one on a phone: a pad you swipe across to move
  // and tap to choose, with the buttons beneath it. Arrow keys, Return, Escape and the
  // space bar work too while it is open.
  import type { Entity } from "../../../shared/protocol";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";

  let { entity, player }: { entity: Entity; player?: Entity } = $props();

  const send = (command: string) => home.call(entity.id, "send_command", { command });
  let asleep = $derived(entity.state !== "on");
  let apps = $derived(Array.isArray(player?.attributes.source_list) ? (player!.attributes.source_list as string[]) : []);
  let flash = $state<string | null>(null);
  function press(command: string) {
    send(command);
    flash = command;
    setTimeout(() => flash === command && (flash = null), 220);
  }

  // The pad: every STEP of travel is one move in that direction, so a long swipe goes
  // further; a touch that hardly moves is a press of Select.
  const STEP = 46;
  let from: { x: number; y: number } | null = null;
  let moved = false;
  function down(event: PointerEvent) {
    (event.currentTarget as HTMLElement).setPointerCapture(event.pointerId);
    from = { x: event.clientX, y: event.clientY };
    moved = false;
  }
  function move(event: PointerEvent) {
    if (!from) return;
    const dx = event.clientX - from.x;
    const dy = event.clientY - from.y;
    if (Math.max(Math.abs(dx), Math.abs(dy)) < STEP) return;
    press(Math.abs(dx) > Math.abs(dy) ? (dx > 0 ? "right" : "left") : dy > 0 ? "down" : "up");
    from = { x: event.clientX, y: event.clientY };
    moved = true;
  }
  function up() {
    if (from && !moved) press("select");
    from = null;
  }

  const KEYS: Record<string, string> = { ArrowUp: "up", ArrowDown: "down", ArrowLeft: "left", ArrowRight: "right", Enter: "select", Backspace: "menu", " ": "play_pause" };
  function key(event: KeyboardEvent) {
    const command = KEYS[event.key];
    if (!command || (event.target as HTMLElement)?.closest("input, select, textarea")) return;
    event.preventDefault();
    press(command);
  }
</script>

<svelte:window onkeydown={key} />

<div class="remote">
  <div
    class="pad"
    class:lit={flash !== null}
    role="application"
    aria-label="Touch pad: swipe to move, tap to select"
    onpointerdown={down}
    onpointermove={move}
    onpointerup={up}
    onpointercancel={() => (from = null)}
  >
    <span class="hint up" class:on={flash === "up"}><Icon name="up" size="1.3rem" /></span>
    <span class="hint down" class:on={flash === "down"}><Icon name="down" size="1.3rem" /></span>
    <span class="hint left" class:on={flash === "left"}><Icon name="back" size="1.3rem" /></span>
    <span class="hint right" class:on={flash === "right"}><span class="flip"><Icon name="back" size="1.3rem" /></span></span>
    <span class="dot" class:on={flash === "select"}></span>
  </div>

  <div class="keys">
    <button class="key" class:on={flash === "menu"} onclick={() => press("menu")}><Icon name="back" size="1.5rem" /><span>Back</span></button>
    <button class="key" class:on={flash === "home"} onclick={() => press("home")}><Icon name="tv" size="1.5rem" /><span>TV</span></button>
    <button class="key" class:on={flash === "play_pause"} onclick={() => press("play_pause")}><Icon name="play" size="1.5rem" /><span>Play / Pause</span></button>
    <button class="key" class:on={flash === "volume_down"} onclick={() => press("volume_down")}><Icon name="minus" size="1.5rem" /><span>Volume</span></button>
    <button class="key" class:on={flash === "volume_up"} onclick={() => press("volume_up")}><Icon name="plus" size="1.5rem" /><span>Volume</span></button>
    <button class="key" class:on={flash === "wakeup" || flash === "suspend"} onclick={() => press(asleep ? "wakeup" : "suspend")}><Icon name="power" size="1.5rem" /><span>{asleep ? "Wake" : "Sleep"}</span></button>
  </div>

  {#if apps.length && player}
    <div class="apps">
      {#each apps.slice(0, 12) as app (app)}
        <button class="app" aria-pressed={player.attributes.source === app || player.attributes.app_name === app} onclick={() => home.call(player.id, "select_source", { source: app })}>{app}</button>
      {/each}
    </div>
  {/if}
</div>

<style>
  .remote {
    display: flex;
    flex-direction: column;
    gap: 0.75rem;
  }
  .pad {
    position: relative;
    height: min(17rem, 38vh);
    border-radius: 1.6rem;
    background: radial-gradient(120% 120% at 50% 0%, rgba(255, 255, 255, 0.13), rgba(255, 255, 255, 0.05));
    box-shadow: inset 0 0 0 1px var(--hairline, rgba(255, 255, 255, 0.12)), inset 0 1px 0 rgba(255, 255, 255, 0.14);
    touch-action: none;
    cursor: grab;
    user-select: none;
    -webkit-user-select: none;
    transition: background 180ms ease;
  }
  .pad.lit {
    background: radial-gradient(120% 120% at 50% 0%, rgba(255, 255, 255, 0.19), rgba(255, 255, 255, 0.08));
  }
  .hint {
    position: absolute;
    display: flex;
    color: rgba(255, 255, 255, 0.28);
    transition: color 160ms ease, transform 160ms ease;
    pointer-events: none;
  }
  .hint.on {
    color: #fff;
  }
  .hint.up { top: 0.7rem; left: 50%; translate: -50% 0; }
  .hint.down { bottom: 0.7rem; left: 50%; translate: -50% 0; }
  .hint.left { left: 0.7rem; top: 50%; translate: 0 -50%; }
  .hint.right { right: 0.7rem; top: 50%; translate: 0 -50%; }
  .flip {
    display: flex;
    transform: scaleX(-1);
  }
  .dot {
    position: absolute;
    left: 50%;
    top: 50%;
    width: 3.4rem;
    height: 3.4rem;
    translate: -50% -50%;
    border-radius: 50%;
    box-shadow: inset 0 0 0 1.5px rgba(255, 255, 255, 0.22);
    transition: background 160ms ease, transform 160ms ease;
    pointer-events: none;
  }
  .dot.on {
    background: rgba(255, 255, 255, 0.85);
    transform: scale(0.9);
  }
  .keys {
    display: grid;
    grid-template-columns: repeat(3, minmax(0, 1fr));
    gap: 0.5rem;
  }
  .key {
    min-height: 3.6rem;
    border-radius: 1rem;
    background: var(--fill, rgba(255, 255, 255, 0.1));
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 0.15rem;
    font-size: 0.75rem;
    font-weight: 600;
    color: rgba(255, 255, 255, 0.72);
    transition: background 140ms ease, transform 140ms var(--ease-out, ease);
  }
  .key :global(svg) {
    color: #fff;
  }
  .key:active,
  .key.on {
    background: rgba(255, 255, 255, 0.26);
    transform: scale(0.96);
  }
  .apps {
    display: flex;
    flex-wrap: wrap;
    gap: 0.4rem;
  }
  .app {
    padding: 0.5rem 0.85rem;
    border-radius: 999px;
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-size: 0.875rem;
    font-weight: 600;
  }
  .app[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
  }
</style>
