<script lang="ts">
  // Profiles in Settings: who this screen is showing, their PIN, the places, and whether
  // this person keeps a separate layout in each.
  import { loadBoard } from "../lib/board.svelte";
  import { CHARACTERS } from "../../../shared/characters";
  import Avatar from "../lib/Avatar.svelte";
  import PhotoCrop from "./PhotoCrop.svelte";
  import { CHARACTER_SETS, editPeople, profile, uploadPhoto } from "../lib/profile.svelte";

  let me = $derived(profile.known?.people.find((p) => p.id === profile.person));
  let places = $derived(profile.known?.places ?? []);
  let here = $derived(places.find((p) => p.id === profile.place));
  let note = $state<string | null>(null);
  let pin = $state("");
  let place = $state("");

  async function act(action: Record<string, unknown>, reload = false) {
    note = await editPeople(action);
    if (!note && reload) await loadBoard();
  }
  async function savePin() {
    if (!me) return;
    await act({ do: "set-pin", person: me.id, pin });
    pin = "";
  }
  let choosingPicture = $state(false);
  // a chosen photograph is first placed and sized within the circle, then sent
  let chosen = $state<File | null>(null);
  function photo(event: Event) {
    const input = event.currentTarget as HTMLInputElement;
    chosen = input.files?.[0] ?? null;
    input.value = ""; // so choosing the same photograph again is noticed
    choosingPicture = false;
  }
  async function usePhoto(picture: Blob) {
    if (me) note = await uploadPhoto(me.id, new File([picture], "picture.jpg", { type: "image/jpeg" }));
    chosen = null;
  }
  async function addPlace() {
    if (!place.trim()) return;
    await act({ do: "add-place", name: place.trim() });
    place = "";
  }
</script>

<div class="profiles">
  <div class="row">
    {#if me}<Avatar person={me} size="3.25rem" />{/if}
    <div class="who">
      <b>{me ? me.name : "Everyone"}</b>
      <span>{me ? `${me.name}'s own layout` : "The home's shared layout"}{here ? ` · ${here.name}` : ""}</span>
    </div>
    <button class="plain" onclick={() => (profile.choosing = true)}>Switch…</button>
  </div>

  {#if me}
    <div class="row">
      <span class="name">Picture</span>
      <button class="plain" onclick={() => (choosingPicture = !choosingPicture)}>Choose a character</button>
      <label class="plain upload">Use a photo<input type="file" accept="image/*" onchange={photo} /></label>
    </div>
    {#if chosen}
      <PhotoCrop file={chosen} onuse={usePhoto} oncancel={() => (chosen = null)} />
    {/if}
    {#if choosingPicture}
      <span class="set">Hearth originals</span>
      <div class="characters drawn">
        {#each CHARACTERS as character (character.id)}
          <button aria-pressed={!me.photo && me.avatar === `art:${character.id}`} aria-label={character.name} title={character.name} onclick={() => act({ do: "set-avatar", person: me!.id, avatar: `art:${character.id}` })}>
            <svg viewBox="0 0 100 100" aria-hidden="true">{@html character.art}</svg>
          </button>
        {/each}
      </div>
      {#each CHARACTER_SETS as set (set.name)}
        <span class="set">{set.name}</span>
        <div class="characters">
          {#each set.characters as character (character)}
            <button aria-pressed={!me.photo && me.avatar === character} aria-label={character} onclick={() => act({ do: "set-avatar", person: me!.id, avatar: character })}>{character}</button>
          {/each}
        </div>
      {/each}
      <div class="characters">
        <button class="none" aria-pressed={!me.photo && !me.avatar} onclick={() => act({ do: "set-avatar", person: me!.id, avatar: "" })}>{me.name.slice(0, 1).toUpperCase()}</button>
      </div>
      <p class="about">For a particular character, use a photo: any picture you have of it works.</p>
    {/if}
    <form class="row" onsubmit={(event) => { event.preventDefault(); void savePin(); }}>
      <input type="password" inputmode="numeric" autocomplete="off" maxlength="8" placeholder={me.locked ? "A new PIN, or leave empty to remove it" : "Set a PIN (4 to 8 digits)"} bind:value={pin} aria-label="PIN" />
      <button class="plain" type="submit" disabled={pin.length > 0 && pin.length < 4}>{pin ? "Set PIN" : me.locked ? "Remove PIN" : "Set PIN"}</button>
    </form>
    {#each places as item (item.id)}
      <div class="row">
        <span class="name">In the {item.name}</span>
        <div class="segments">
          <button aria-pressed={!me.own.includes(item.id)} onclick={() => act({ do: "place-mode", person: me!.id, place: item.id, mode: "mirror" }, true)}>Mirror mine</button>
          <button aria-pressed={me.own.includes(item.id)} onclick={() => act({ do: "place-mode", person: me!.id, place: item.id, mode: "own" }, true)}>Its own</button>
        </div>
      </div>
    {/each}
  {/if}

  <form class="row" onsubmit={(event) => { event.preventDefault(); void addPlace(); }}>
    <input placeholder="Add a place (a room with a screen)" bind:value={place} aria-label="A new place" />
    <button class="plain" type="submit" disabled={!place.trim()}>Add place</button>
  </form>
  {#if note}<p class="note">{note}</p>{/if}
</div>

<style>
  .profiles {
    display: flex;
    flex-direction: column;
    gap: 0.75rem;
  }
  .row {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 0.6rem;
  }
  .who {
    flex: 1;
    display: flex;
    flex-direction: column;
  }
  .who b {
    font-size: 1.0625rem;
  }
  .who span,
  .name {
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    font-size: 0.9375rem;
  }
  .name {
    flex: 1;
  }
  input {
    flex: 1 1 12rem;
    min-width: 0;
    min-height: 2.875rem;
    padding: 0 0.9rem;
    border: 0;
    border-radius: var(--r-control, 0.85rem);
    background: var(--fill, rgba(255, 255, 255, 0.1));
    color: inherit;
    font: inherit;
  }
  .plain {
    min-height: 2.875rem;
    padding: 0 1rem;
    border-radius: var(--r-control, 0.85rem);
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-weight: 600;
  }
  .plain:disabled {
    opacity: 0.4;
  }
  .note {
    margin: 0;
    color: #ff6961;
    font-size: 0.9375rem;
  }
  .upload {
    display: inline-flex;
    align-items: center;
    cursor: pointer;
  }
  .upload input {
    display: none;
  }
  .characters {
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(3rem, 1fr));
    gap: 0.35rem;
  }
  .characters button {
    aspect-ratio: 1;
    border-radius: 50%;
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-size: 1.6rem;
    line-height: 1;
  }
  .characters .none {
    font-size: 1.1rem;
    font-weight: 700;
  }
  .characters button[aria-pressed="true"] {
    box-shadow: 0 0 0 2.5px var(--accent, #0a84ff);
  }
  .set {
    font-size: 0.8125rem;
    font-weight: 600;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    margin-bottom: -0.35rem;
  }
  .about {
    margin: 0;
    font-size: 0.8125rem;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
  }
  .characters.drawn {
    grid-template-columns: repeat(auto-fill, minmax(4.25rem, 1fr));
    gap: 0.5rem;
  }
  .characters.drawn button {
    padding: 0;
    overflow: hidden;
    background: none;
  }
  .characters.drawn svg {
    display: block;
    width: 100%;
    height: 100%;
  }
</style>
