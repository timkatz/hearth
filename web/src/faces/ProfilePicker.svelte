<script lang="ts">
  // "Who is this?" Everyone who uses Hearth, to choose between; and where this screen is.
  import Avatar from "../lib/Avatar.svelte";
  import { loadBoard } from "../lib/board.svelte";
  import { choose, editPeople, profile, setPlace, unlock } from "../lib/profile.svelte";


  let people = $derived(profile.known?.people ?? []);
  let places = $derived(profile.known?.places ?? []);
  let asking = $state<string | null>(null); // the locked person whose PIN is being typed
  let pin = $state("");
  let wrong = $state(false);
  let adding = $state(false);
  let name = $state("");

  async function enter(id: string | null) {
    choose(id);
    profile.choosing = false;
    await loadBoard();
  }
  function pick(person: { id: string; locked: boolean }) {
    if (person.locked && !profile.keys[person.id]) {
      asking = person.id;
      pin = "";
      wrong = false;
    } else void enter(person.id);
  }
  async function tryPin() {
    if (!asking) return;
    if (await unlock(asking, pin)) {
      const id = asking;
      asking = null;
      await enter(id);
    } else {
      wrong = true;
      pin = "";
    }
  }
  async function add() {
    if (!name.trim()) return;
    await editPeople({ do: "add-person", name: name.trim() });
    name = "";
    adding = false;
  }
</script>

<div class="picker" role="dialog" aria-label="Who is using Hearth?">
  <h1>Who's this?</h1>
  <div class="people">
    {#each people as person (person.id)}
      <button class="person" aria-pressed={profile.person === person.id} onclick={() => pick(person)}>
        <span class="face"><Avatar {person} />{#if person.locked}<i aria-label="Has a PIN">●</i>{/if}</span>
        <span>{person.name}</span>
      </button>
    {/each}
    <button class="person" aria-pressed={profile.asked && !profile.person} onclick={() => enter(null)}>
      <span class="face home">⌂</span>
      <span>Everyone</span>
    </button>
    <button class="person" onclick={() => (adding = true)}>
      <span class="face add">+</span>
      <span>Add</span>
    </button>
  </div>

  {#if asking}
    <form class="pin" onsubmit={(event) => { event.preventDefault(); void tryPin(); }}>
      <label for="pin">{people.find((p) => p.id === asking)?.name}'s PIN</label>
      <!-- svelte-ignore a11y_autofocus -->
      <input id="pin" type="password" inputmode="numeric" autocomplete="off" maxlength="8" bind:value={pin} autofocus />
      <button type="submit" disabled={pin.length < 4}>Open</button>
      {#if wrong}<p class="note">That PIN isn't right.</p>{/if}
    </form>
  {/if}
  {#if adding}
    <form class="pin" onsubmit={(event) => { event.preventDefault(); void add(); }}>
      <label for="new-name">A new person's name</label>
      <!-- svelte-ignore a11y_autofocus -->
      <input id="new-name" bind:value={name} autofocus />
      <button type="submit" disabled={!name.trim()}>Add</button>
    </form>
  {/if}

  {#if places.length}
    <div class="where">
      <span>This screen is in</span>
      <div class="chips">
        <button aria-pressed={!profile.place} onclick={() => setPlace(null)}>No particular place</button>
        {#each places as place (place.id)}
          <button aria-pressed={profile.place === place.id} onclick={() => setPlace(place.id)}>{place.name}</button>
        {/each}
      </div>
    </div>
  {/if}
  {#if profile.asked}<button class="close" onclick={() => (profile.choosing = false)}>Cancel</button>{/if}
</div>

<style>
  .picker {
    position: fixed;
    inset: 0;
    z-index: 60;
    display: flex;
    flex-direction: column;
    align-items: center;
    justify-content: center;
    gap: 2rem;
    padding: 2rem;
    background: radial-gradient(120% 90% at 50% 0%, #23243a, #0b0b12);
    color: #fff;
    animation: fade-in 220ms ease;
    overflow-y: auto;
  }
  h1 {
    margin: 0;
    font-size: clamp(1.8rem, 5vw, 3rem);
    font-weight: 700;
    letter-spacing: -0.02em;
  }
  .people {
    display: flex;
    flex-wrap: wrap;
    justify-content: center;
    gap: 1.6rem 2rem;
    max-width: 58rem;
  }
  .person {
    background: none;
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.7rem;
    font-size: 1.05rem;
    font-weight: 600;
    color: rgba(255, 255, 255, 0.75);
    transition: transform 180ms var(--ease-out, ease), color 180ms ease;
  }
  .person:hover,
  .person[aria-pressed="true"] {
    color: #fff;
    transform: scale(1.06);
  }
  .face {
    position: relative;
    width: 6.5rem;
    height: 6.5rem;
    border-radius: 50%;
    display: grid;
    place-items: center;
    font-size: 2.6rem;
    font-weight: 700;
    color: #fff;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.35), 0 0.6rem 1.6rem rgba(0, 0, 0, 0.4);
  }
  .person[aria-pressed="true"] .face {
    outline: 3px solid #fff;
    outline-offset: 4px;
    border-radius: 50%;
  }
  .face.home,
  .face.add {
    background: rgba(255, 255, 255, 0.12);
    font-weight: 400;
  }
  .face i {
    position: absolute;
    right: 0.15rem;
    bottom: 0.15rem;
    width: 1.6rem;
    height: 1.6rem;
    border-radius: 50%;
    background: #1c1c1e;
    font-size: 0.6rem;
    font-style: normal;
    display: grid;
    place-items: center;
  }
  .pin {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    justify-content: center;
    gap: 0.6rem;
  }
  .pin label {
    width: 100%;
    text-align: center;
    color: rgba(255, 255, 255, 0.7);
  }
  .pin input {
    width: 12rem;
    min-height: 2.875rem;
    padding: 0 0.9rem;
    border: 0;
    border-radius: 0.85rem;
    background: rgba(255, 255, 255, 0.12);
    color: #fff;
    font: inherit;
    font-size: 1.2rem;
    text-align: center;
  }
  .pin button,
  .close,
  .chips button {
    min-height: 2.875rem;
    padding: 0 1.1rem;
    border-radius: 0.85rem;
    background: rgba(255, 255, 255, 0.12);
    font-weight: 600;
  }
  .pin button[type="submit"] {
    background: var(--accent, #0a84ff);
  }
  .pin button:disabled {
    opacity: 0.4;
  }
  .note {
    width: 100%;
    margin: 0;
    text-align: center;
    color: #ff6961;
  }
  .where {
    display: flex;
    flex-direction: column;
    align-items: center;
    gap: 0.6rem;
    color: rgba(255, 255, 255, 0.6);
  }
  .chips {
    display: flex;
    flex-wrap: wrap;
    justify-content: center;
    gap: 0.4rem;
  }
  .chips button[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
  }
  .close {
    background: none;
    color: rgba(255, 255, 255, 0.6);
  }
</style>
