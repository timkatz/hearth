<script lang="ts">
  import { onMount } from "svelte";
  // first, so every request made from here on says whose layout is meant
  import { choose, loadPeople, profile } from "./lib/profile.svelte";
  import ProfilePicker from "./faces/ProfilePicker.svelte";
  import HomeFace from "./faces/HomeFace.svelte";
  import { board, loadBoard, saveBoard } from "./lib/board.svelte";
  import { home } from "./lib/home.svelte";
  import { watchPosture, type Posture } from "./lib/posture";
  import { ui } from "./lib/ui.svelte";
  import Standby from "./standby/Standby.svelte";

  // ?standby opens straight into standby; ?standby=flip also picks the face, for this visit only.
  let visitFace = $state(new URLSearchParams(location.search).get("standby") || null);
  let layout = $derived(board.layout);
  let activeFace = $derived(visitFace ?? layout?.standby.active ?? "digital");
  let posture = $state<Posture>({ kind: "flat" });
  let folded = $derived(posture.kind !== "flat");
  let idleTimer: ReturnType<typeof setTimeout> | undefined;

  // Any touch or key press restarts the countdown to standby.
  function armIdle() {
    clearTimeout(idleTimer);
    const seconds = layout?.standby.idleSeconds ?? 0;
    if (seconds > 0) idleTimer = setTimeout(() => (ui.standby = true), seconds * 1000);
  }

  onMount(() => watchPosture((next) => (posture = next)));
  onMount(async () => {
    const known = await loadPeople();
    await loadBoard();
    // a profile that is locked on this screen, or gone: back to the home's layout, and ask
    if (board.error && profile.person) {
      choose(null);
      profile.asked = false;
      board.error = null;
      await loadBoard();
    }
    armIdle();
    // the first time on a screen, when there are people to choose between, ask who this is
    if (known?.people.length && !profile.asked) profile.choosing = true;
  });

  function selectStandbyFace(id: string) {
    if (!layout) return;
    visitFace = null;
    layout.standby.active = id;
    void saveBoard();
  }

  function exitStandby() {
    ui.standby = false;
    armIdle();
  }
</script>

<svelte:window onpointerdown={armIdle} onkeydown={armIdle} />

{#if board.error}
  <p class="notice">Could not load the layout. {board.error}</p>
{:else if !layout}
  <p class="notice">Loading…</p>
{:else if posture.kind !== "flat"}
  <!-- Half-open folding phone: the clock on one half, the controls on the other.
       In clamshell the clock is the standing half and the controls lie flat. -->
  <div
    class="split {posture.kind}"
    style:--first={posture.first === undefined ? null : `${posture.first}px`}
    style:--crease="{posture.gap}px"
  >
    <div class="leaf">
      <Standby context={layout.context} active={activeFace} onselect={selectStandbyFace} onexit={() => {}} />
    </div>
    <div class="leaf">
      <HomeFace face={layout.faces[0]!} />
    </div>
  </div>
{:else if ui.standby}
  <Standby context={layout.context} active={activeFace} onselect={selectStandbyFace} onexit={exitStandby} />
{:else}
  <HomeFace face={layout.faces[0]!} />
{/if}

{#if profile.choosing}<ProfilePicker />{/if}

{#if layout && !home.connected}
  <div class="offline" role="status">Reconnecting…</div>
{:else if home.mode === "mock" && !ui.standby && !folded}
  <div class="offline quiet" role="status">Mock home</div>
{/if}

<style>
  .split {
    height: 100%;
    display: grid;
    gap: var(--crease, 0px);
    background: #000;
  }
  .split.book {
    grid-template-columns: var(--first, 1fr) minmax(0, 1fr);
  }
  .split.laptop {
    grid-template-rows: var(--first, 1fr) minmax(0, 1fr);
  }
  .leaf {
    min-width: 0;
    min-height: 0;
    overflow: hidden;
  }
  .notice {
    margin: 0;
    height: 100%;
    display: flex;
    align-items: center;
    justify-content: center;
    font-size: 1.25rem;
  }
  .offline {
    position: fixed;
    left: 50%;
    bottom: max(0.35rem, env(safe-area-inset-bottom));
    transform: translateX(-50%);
    padding: 0.3rem 0.8rem;
    border-radius: 0.8rem;
    background: rgba(255, 69, 58, 0.92);
    font-size: 0.75rem;
    font-weight: 600;
    pointer-events: none;
  }
  .offline.quiet {
    background: rgba(0, 0, 30, 0.28);
    font-weight: 500;
  }
</style>
