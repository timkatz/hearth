// How a folding phone is being held. Flat covers everything without a crease in play:
// ordinary phones and tablets, a folding phone closed, and one opened all the way.
//   book:   half-open with an upright crease, two tall halves side by side
//   laptop: half-open on a table (clamshell), a standing half above a flat half
export type Posture =
  | { kind: "flat" }
  // `first` is the size in px of the left (book) or top (laptop) half when the browser
  // reports it; without it the halves are equal. `gap` is the width of the crease.
  | { kind: "book" | "laptop"; first?: number; gap: number };

export interface Segment {
  left: number;
  right: number;
  top: number;
  bottom: number;
}

const ALIGN_TOLERANCE_PX = 2;

export function classify(segments: Segment[] | null, halfOpen: boolean, width: number, height: number): Posture {
  if (segments?.length === 2) {
    const [a, b] = [...segments].sort((x, y) => x.left - y.left || x.top - y.top) as [Segment, Segment];
    if (Math.abs(a.top - b.top) <= ALIGN_TOLERANCE_PX && b.left >= a.right)
      return { kind: "book", first: a.right, gap: b.left - a.right };
    if (Math.abs(a.left - b.left) <= ALIGN_TOLERANCE_PX && b.top >= a.bottom)
      return { kind: "laptop", first: a.bottom, gap: b.top - a.bottom };
  }
  // Half-open but the browser gives no crease position. The hinge of a book-style folding
  // phone runs along its long edge, so held upright it is a book and on its side a laptop.
  if (halfOpen) return { kind: height >= width ? "book" : "laptop", gap: 0 };
  return { kind: "flat" };
}

type Override = Posture["kind"] | null;
let override: Override = null;

function read(): Posture {
  // ?posture=book or ?posture=laptop fakes a fold, to check the layouts in any browser.
  const asked = override ?? new URLSearchParams(location.search).get("posture");
  if (asked === "book" || asked === "laptop") return { kind: asked, gap: 0 };
  if (asked === "flat") return { kind: "flat" };

  const w = window as any;
  const raw: any[] | null = w.visualViewport?.segments ?? w.viewportSegments ?? null;
  const segments = raw?.length
    ? raw.map((r) => ({ left: r.left ?? r.x, right: r.right ?? r.x + r.width, top: r.top ?? r.y, bottom: r.bottom ?? r.y + r.height }))
    : null;
  const halfOpen = (navigator as any).devicePosture?.type === "folded";
  return classify(segments, halfOpen, innerWidth, innerHeight);
}

/** Calls `onChange` now and whenever the posture may have changed. Returns a stop function. */
export function watchPosture(onChange: (posture: Posture) => void): () => void {
  const update = () => onChange(read());
  // A native shell knows the hinge better than the browser does; it can say so here.
  (window as any).hearthSetPosture = (kind: Override) => {
    override = kind;
    update();
  };
  const devicePosture = (navigator as any).devicePosture;
  addEventListener("resize", update);
  window.visualViewport?.addEventListener("resize", update);
  devicePosture?.addEventListener?.("change", update);
  update();
  return () => {
    removeEventListener("resize", update);
    window.visualViewport?.removeEventListener("resize", update);
    devicePosture?.removeEventListener?.("change", update);
  };
}
