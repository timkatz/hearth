<script lang="ts">
  // A person's picture: their photograph, a character they chose, or their initial.
  import { characterOf } from "../../../shared/characters";
  let { person, size = "6.5rem" }: { person: { id: string; name: string; avatar?: string; photo?: number }; size?: string } = $props();
  const COLORS = ["#5e5ce6", "#ff9f0a", "#30d158", "#ff375f", "#64d2ff", "#bf5af2", "#ffd60a", "#ac8e68"];
  let drawn = $derived(characterOf(person.avatar));
  let color = $derived(COLORS[[...person.id].reduce((sum, c) => sum + c.charCodeAt(0), 0) % COLORS.length]);
</script>

<span class="avatar" style:--size={size} style:background={color}>
  {#if person.photo}
    <img src="/api/profiles/photo/{person.id}?v={person.photo}" alt="" />
  {:else if drawn}
    <!-- one of Hearth's own characters: its drawing is ours, so it is safe to place as markup -->
    <svg viewBox="0 0 100 100" aria-hidden="true">{@html drawn.art}</svg>
  {:else if person.avatar}
    <span class="character">{person.avatar}</span>
  {:else}
    {person.name.slice(0, 1).toUpperCase()}
  {/if}
</span>

<style>
  .avatar {
    width: var(--size);
    height: var(--size);
    border-radius: 50%;
    display: grid;
    place-items: center;
    overflow: hidden;
    font-size: calc(var(--size) * 0.4);
    font-weight: 700;
    color: #fff;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.35), 0 0.6rem 1.6rem rgba(0, 0, 0, 0.4);
    flex: none;
  }
  img,
  svg {
    width: 100%;
    height: 100%;
    object-fit: cover;
    display: block;
  }
  .character {
    font-size: calc(var(--size) * 0.56);
    line-height: 1;
  }
</style>
