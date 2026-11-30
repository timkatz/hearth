<script lang="ts">
  // Playlists of paintings: browse what Hearth has, tap a painting to put it in a playlist or
  // take it out. Playlists are saved with the layout on the server, so every screen has them.
  import { board, faceLook, setFaceOption, setPlaylists } from "../lib/board.svelte";
  import { remote } from "../lib/remote.svelte";
  import Sheet from "../lib/Sheet.svelte";

  interface Work {
    title: string;
    artist: string;
    date: string;
    image: string;
    link: string;
    ratio?: number;
  }
  let { onclose, onchange }: { onclose: () => void; onchange?: () => void } = $props();

  let playlists = $derived(board.layout?.standby.playlists ?? []);
  let chosen = $state<string | null>(null);
  let current = $derived(playlists.find((list) => list.id === chosen) ?? playlists[0]);
  let showing = $derived(faceLook("art").art);

  // What is being browsed: "mine" is the playlist itself, otherwise a collection.
  let source = $state("all");
  const sources = remote<{ id: string; name: string; playlist?: boolean }[]>(() => "/api/art", () => null, 3600_000);
  const found = remote<Work[]>(() => (source === "mine" ? null : `/api/art?collection=${encodeURIComponent(source)}`), () => source, 3600_000);
  let shown = $derived(source === "mine" ? (current?.works ?? []) : Array.isArray(found.data) ? found.data : []);
  let inList = $derived(new Set((current?.works ?? []).map((work) => work.image)));

  function save(next: typeof playlists) {
    setPlaylists(next);
    onchange?.();
  }
  function create() {
    const id = Math.random().toString(36).slice(2, 10);
    save([...playlists, { id, name: `Playlist ${playlists.length + 1}`, shared: false, works: [] }]);
    chosen = id;
    if (source === "mine") source = "all";
  }
  // someone else's shared playlist can be shown here, but only they can change it
  let theirs = $derived(!!current?.owner);
  function share(shared: boolean) {
    if (!current || theirs) return;
    save(playlists.map((list) => (list.id === current!.id ? { ...list, shared } : list)));
  }
  function toggle(work: Work) {
    if (!current || theirs) return;
    const works = inList.has(work.image) ? current.works.filter((w) => w.image !== work.image) : [...current.works, { title: work.title, artist: work.artist, date: work.date, image: work.image, link: work.link, ratio: work.ratio }];
    save(playlists.map((list) => (list.id === current!.id ? { ...list, works } : list)));
  }
  function rename(name: string) {
    if (!current || !name.trim()) return;
    save(playlists.map((list) => (list.id === current!.id ? { ...list, name: name.trim() } : list)));
  }
  let sure = $state(false);
  function remove() {
    if (!current) return;
    if (!sure) {
      sure = true;
      setTimeout(() => (sure = false), 3000);
      return;
    }
    if (showing === `playlist:${current.id}`) setFaceOption("art", { art: "all" });
    save(playlists.filter((list) => list.id !== current!.id));
    chosen = null;
    sure = false;
    source = "all";
  }
  const thumb = (work: Work) => `/api/art/image?w=480&u=${encodeURIComponent(work.image)}`;
</script>

<Sheet title="Playlists" {onclose} wide>
  <div class="curator">
    <div class="lists">
      {#each playlists as list (list.id)}
        <button class="chip" aria-pressed={current?.id === list.id} onclick={() => { chosen = list.id; if (list.owner) source = "mine"; }}>{list.name}<i>{list.owner ? `${list.owner} · ` : ""}{list.works.length}</i></button>
      {/each}
      <button class="chip new" onclick={create}>New playlist</button>
    </div>

    {#if current}
      <div class="bar">
        {#if theirs}
          <p class="theirs">{current.owner}'s playlist. You can show it, but only they can change it.</p>
        {:else}
          <input aria-label="Playlist name" value={current.name} onchange={(event) => rename(event.currentTarget.value)} />
        {/if}
        <button class="act" aria-pressed={showing === `playlist:${current.id}`} disabled={!current.works.length} onclick={() => setFaceOption("art", { art: `playlist:${current!.id}` })}>
          {showing === `playlist:${current.id}` ? "Showing on the Art face" : "Show on the Art face"}
        </button>
        {#if !theirs}
          <button class="act" aria-pressed={current.shared} onclick={() => share(!current!.shared)}>{current.shared ? "Shared with everyone" : "Only mine"}</button>
          <button class="act danger" onclick={remove}>{sure ? "Tap again to delete" : "Delete"}</button>
        {/if}
      </div>

      <div class="sources">
        <button class="chip" aria-pressed={source === "mine"} onclick={() => (source = "mine")}>In this playlist</button>
        {#each (sources.data ?? []).filter((item) => !item.playlist) as item (item.id)}
          <button class="chip" disabled={theirs} aria-pressed={source === item.id} onclick={() => (source = item.id)}>{item.name}</button>
        {/each}
      </div>

      <div class="grid">
        {#each shown as work (work.image)}
          <button class="work" disabled={theirs} aria-pressed={inList.has(work.image)} aria-label="{work.title} by {work.artist}" onclick={() => toggle(work)}>
            <img loading="lazy" src={thumb(work)} alt="" />
            <span class="mark">{inList.has(work.image) ? "✓" : "+"}</span>
            <span class="name"><b>{work.title}</b>{work.artist}</span>
          </button>
        {:else}
          <p class="none">{source === "mine" ? "Nothing in this playlist yet. Choose a collection above and tap paintings to add them." : found.failed ? "The paintings can't be reached right now." : "Fetching paintings…"}</p>
        {/each}
      </div>
    {:else}
      <p class="none">A playlist is a set of paintings you choose, shown on the Art face on every screen. Make one to begin.</p>
    {/if}
  </div>
</Sheet>

<style>
  .curator {
    display: flex;
    flex-direction: column;
    gap: 0.9rem;
    min-height: 0;
    height: 100%;
  }
  .lists,
  .sources {
    display: flex;
    flex-wrap: wrap;
    gap: 0.4rem;
  }
  .sources {
    padding-top: 0.2rem;
    border-top: 1px solid var(--hairline, rgba(255, 255, 255, 0.1));
    padding-top: 0.9rem;
  }
  .chip {
    display: inline-flex;
    align-items: center;
    gap: 0.45rem;
    padding: 0.5rem 0.9rem;
    border-radius: 999px;
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .chip i {
    font-style: normal;
    font-size: 0.8rem;
    opacity: 0.6;
  }
  .chip[aria-pressed="true"] {
    background: var(--accent, #0a84ff);
    color: #fff;
  }
  .chip.new {
    background: none;
    box-shadow: inset 0 0 0 1.5px rgba(255, 255, 255, 0.25);
  }
  .bar {
    display: flex;
    flex-wrap: wrap;
    gap: 0.5rem;
  }
  .bar input {
    flex: 1 1 12rem;
    min-width: 0;
    min-height: 2.875rem;
    padding: 0 0.9rem;
    border-radius: var(--r-control, 0.85rem);
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font: inherit;
    font-weight: 600;
    color: inherit;
    border: 0;
  }
  .act {
    min-height: 2.875rem;
    padding: 0 1rem;
    border-radius: var(--r-control, 0.85rem);
    background: var(--fill, rgba(255, 255, 255, 0.1));
    font-size: 0.9375rem;
    font-weight: 600;
  }
  .act[aria-pressed="true"] {
    background: linear-gradient(180deg, #fff, #ececf2);
    color: #1c1c1e;
  }
  .act:disabled {
    opacity: 0.4;
  }
  .act.danger {
    color: #ff6961;
  }
  .grid {
    flex: 1;
    min-height: 12rem;
    overflow-y: auto;
    display: grid;
    grid-template-columns: repeat(auto-fill, minmax(10.5rem, 1fr));
    gap: 0.7rem;
    grid-auto-rows: 8.5rem;
    align-content: start;
    padding-bottom: 0.5rem;
  }
  .work {
    position: relative;
    height: 8.5rem;
    border-radius: 0.9rem;
    overflow: hidden;
    background: rgba(255, 255, 255, 0.06);
    text-align: left;
    transition: transform 160ms var(--ease-out, ease);
  }
  .work:active {
    transform: scale(0.97);
  }
  .work img {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }
  .work[aria-pressed="true"] {
    box-shadow: 0 0 0 3px var(--accent, #0a84ff);
  }
  .mark {
    position: absolute;
    top: 0.45rem;
    right: 0.45rem;
    width: 1.7rem;
    height: 1.7rem;
    border-radius: 50%;
    display: grid;
    place-items: center;
    background: rgba(12, 12, 16, 0.6);
    color: #fff;
    font-weight: 700;
    font-size: 1rem;
  }
  .work[aria-pressed="true"] .mark {
    background: var(--accent, #0a84ff);
  }
  .name {
    position: absolute;
    left: 0;
    right: 0;
    bottom: 0;
    padding: 1.4rem 0.6rem 0.45rem;
    background: linear-gradient(transparent, rgba(0, 0, 0, 0.78));
    color: #fff;
    font-size: 0.72rem;
    line-height: 1.25;
    display: flex;
    flex-direction: column;
  }
  .name b {
    font-size: 0.8rem;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .none {
    grid-column: 1 / -1;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    font-size: 0.95rem;
    padding: 1rem 0;
  }
  .theirs {
    flex: 1 1 12rem;
    align-self: center;
    margin: 0;
    color: var(--label-2, rgba(255, 255, 255, 0.6));
    font-size: 0.95rem;
  }
  .chip:disabled {
    opacity: 0.4;
  }
</style>
