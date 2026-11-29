// Data a widget fetches from the server rather than receiving as live state: a list's
// entries, a calendar's events, a sensor's history, a collection of paintings.
// It loads at once, again whenever `watch` changes, and on a timer.
export function remote<T>(url: () => string | null, watch: () => unknown = () => null, everyMs = 5 * 60_000) {
  let data = $state<T | null>(null);
  let failed = $state(false);

  async function load() {
    const address = url();
    if (!address) return;
    try {
      const response = await fetch(address);
      if (!response.ok) throw new Error(String(response.status));
      data = await response.json();
      failed = false;
    } catch {
      failed = true;
    }
  }

  $effect(() => {
    watch();
    void load();
    const timer = setInterval(load, everyMs);
    return () => clearInterval(timer);
  });

  return {
    get data() {
      return data;
    },
    get failed() {
      return failed;
    },
    reload: load,
  };
}
