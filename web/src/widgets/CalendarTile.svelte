<script lang="ts">
  // What's coming up on a calendar: as many events as fit, soonest first.
  import { clockStyle } from "../lib/format";
  import type { Widget } from "../../../shared/layout";
  import type { CalendarEvent } from "../../../shared/protocol";
  import { home } from "../lib/home.svelte";
  import Icon from "../lib/Icon.svelte";
  import { remote } from "../lib/remote.svelte";
  import { ui } from "../lib/ui.svelte";

  let { widget }: { widget: Widget } = $props();
  const calendar = remote<CalendarEvent[]>(
    () => (widget.entity ? `/api/events?entity=${encodeURIComponent(widget.entity)}&days=90` : null),
    () => home.get(widget.entity)?.state,
  );
  let events = $derived(Array.isArray(calendar.data) ? calendar.data : []);

  const DAY_MS = 24 * 3600 * 1000;
  /** "Today 2:30 PM", "Tomorrow", "Saturday", or "Dec 25". */
  function when(event: CalendarEvent): string {
    // A date with no time is a local calendar day, not midnight UTC.
    const start = new Date(event.allDay ? `${event.start.slice(0, 10)}T00:00` : event.start);
    const today = new Date().setHours(0, 0, 0, 0);
    const days = Math.round((new Date(start).setHours(0, 0, 0, 0) - today) / DAY_MS);
    const time = event.allDay ? "" : ` ${start.toLocaleTimeString(undefined, { hour: "numeric", minute: "2-digit", hour12: !clockStyle.hour24 })}`;
    if (days <= 0) return `Today${time}`;
    if (days === 1) return `Tomorrow${time}`;
    if (days < 7) return start.toLocaleDateString(undefined, { weekday: "long" }) + time;
    return start.toLocaleDateString(undefined, { month: "short", day: "numeric" });
  }
</script>

{#if home.needsIcloud(widget.entity)}
  <button class="tile signin" onclick={() => (ui.sheet = { kind: "settings" })}>
    <Icon name="calendar" size="2.4rem" />
    <span class="tile-label">
      <span class="tile-name">{widget.name || home.name(widget.entity)}</span>
      <span class="tile-state">Sign in to iCloud</span>
    </span>
  </button>
{:else}
<section class="tile" aria-label="Upcoming events">
  <div class="head">
    <Icon name="calendar" size="1.6rem" />
    <span class="tile-name">Upcoming</span>
  </div>
  {#if events.length}
    <ul>
      {#each events as event, i (i)}
        <li><span class="title">{event.title}</span><span class="when">{when(event)}</span></li>
      {/each}
    </ul>
  {:else}
    <span class="tile-state">{calendar.failed ? "Unavailable" : "Nothing coming up"}</span>
  {/if}
</section>
{/if}

<style>
  .tile {
    container-type: size;
    align-items: stretch;
    justify-content: flex-start;
    padding: 1rem 1.1rem;
    gap: 0.5rem;
    text-align: left;
  }
  .head {
    display: flex;
    align-items: center;
    gap: 0.6rem;
  }
  ul {
    flex: 1;
    min-height: 0;
    margin: 0;
    padding: 0;
    list-style: none;
    overflow: hidden;
    display: flex;
    flex-direction: column;
    gap: 0.3rem;
  }
  li {
    display: flex;
    justify-content: space-between;
    gap: 0.75rem;
    font-size: 1.0625rem;
    font-weight: 600;
    line-height: 1.5;
  }
  .title {
    min-width: 0;
    white-space: nowrap;
    overflow: hidden;
    text-overflow: ellipsis;
  }
  .when {
    flex-shrink: 0;
    font-weight: 500;
    color: var(--ink-2);
  }
  /* A narrow tile has no room for a title and a date side by side: show the next event
     only, with its date underneath. */
  @container (max-width: 16rem) {
    .tile {
      justify-content: center;
      text-align: center;
    }
    .head {
      justify-content: center;
    }
    li {
      flex-direction: column;
      gap: 0;
      line-height: 1.25;
    }
    li:not(:first-child) {
      display: none;
    }
    .title {
      white-space: normal;
    }
  }
  /* A tall narrow tile has the height for a few. */
  @container (max-width: 16rem) and (min-height: 14rem) {
    li:not(:first-child) {
      display: flex;
    }
    ul {
      gap: 0.8rem;
    }
  }
  .tile.signin {
    align-items: center;
    justify-content: center;
    text-align: center;
    gap: 0.6rem;
  }
</style>
